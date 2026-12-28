FROM ruby:4.1.0-bookworm AS build

ARG BUNDLER_VERSION
ENV RAILS_ENV=production
ENV NODE_ENV=production
ENV NODE_OPTIONS="--max-old-space-size=6144"
ENV NODE_MAJOR=22

RUN apt-get update && \
    apt-get install -y ca-certificates curl gnupg && \
    mkdir -p /etc/apt/keyrings && \
    curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg && \
    echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_$NODE_MAJOR.x nodistro main" | tee /etc/apt/sources.list.d/nodesource.list && \
    apt-get update && \
    apt-get install -y cmake make nodejs graphicsmagick libvips42 libclang-dev

# commonmarker has no precompiled gem for Ruby 4.1 yet, so it is compiled here,
# which needs Rust and libclang.
ENV RUSTUP_HOME=/usr/local/rustup
ENV CARGO_HOME=/usr/local/cargo
ENV PATH=$CARGO_HOME/bin:$PATH
COPY --from=rust:1.100.1-slim-bookworm $RUSTUP_HOME $RUSTUP_HOME
COPY --from=rust:1.100.1-slim-bookworm $CARGO_HOME $CARGO_HOME

WORKDIR /opt/exercism/website

ENV BUNDLE_PATH=/usr/local/bundle
ENV GEM_HOME=$BUNDLE_PATH
ENV GEM_PATH=$BUNDLE_PATH
ENV PATH=$BUNDLE_PATH/bin:$PATH
RUN gem install bundler -v "${BUNDLER_VERSION}"

RUN bundle config set frozen 'true' && \
    bundle config set without 'development test' && \
    bundle config set path "${BUNDLE_PATH}"

RUN gem install propshaft -v 1.3.2 --no-document --install-dir=$BUNDLE_PATH
RUN gem install nokogiri -v 1.18.8 --no-document --install-dir=$BUNDLE_PATH
RUN gem install anycable -v 1.6.0 --no-document --install-dir=$BUNDLE_PATH
RUN gem install oj -v 3.17.8 --no-document --install-dir=$BUNDLE_PATH
RUN gem install rugged -v 1.9.6 --no-document --install-dir=$BUNDLE_PATH
RUN gem install commonmarker -v 3.0.0 --no-document --install-dir=$BUNDLE_PATH
RUN gem install grpc -v 1.73.0 --no-document --install-dir=$BUNDLE_PATH
RUN gem install devise -v 4.9.4 --no-document --install-dir=$BUNDLE_PATH

# Only Gemfile and Gemfile.lock changes require a new bundle install
COPY Gemfile Gemfile.lock ./
RUN bundle install

# Only package.json, pnpm lockfile, settings or patch changes require a new
# pnpm install. pnpm is installed at the version package.json pins.
# The install command is the production one from lib/tasks/pnpm.rake, which
# explains its flags. pnpm applies the patches in patches/ while it installs.
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY patches/ ./patches/
RUN npm install -g "$(node -p 'require("./package.json").packageManager')" && \
    NODE_ENV=development pnpm install --frozen-lockfile --prod

# Copy everything over now
COPY . ./

# Speed things up by precompiling bootsnap
RUN bundle exec bootsnap precompile --gemfile app/ lib/

# This compiles the assets
# During deployment the assets are copied from this image and
# uploaded into s3. The assets left on the machine are not actually
# used leave the assets on here.
#
# EXERCISM_IMAGE_BUILD boots the app without AWS (see config/image_build.rb),
# and these two public values are the only config that ends up in the assets.
ARG WEBSITE_ASSETS_HOST
ARG SENTRY_JS_DSN
RUN EXERCISM_IMAGE_BUILD=1 bundle exec rails r bin/monitor-manifest
#
# assets:precompile also runs the Vite builds (vite_rails hooks into it). The
# browser bundle goes to public/assets/vite, so it goes to S3 with the rest,
# and VITE_RUBY_ASSET_HOST makes it load its chunks from the CDN. The SSR
# bundle goes to vite-ssr, which stays in the image for Puma's SSR plugin.
# The pnpm install above already has Vite, so vite_rails needn't run its own.
RUN EXERCISM_IMAGE_BUILD=1 \
    VITE_RUBY_ASSET_HOST=$WEBSITE_ASSETS_HOST \
    VITE_RUBY_SKIP_ASSETS_PRECOMPILE_INSTALL=true \
    bundle exec rails assets:precompile
RUN bin/cleanup-css

# Deployment uploads the compiled assets to S3. They come out of here as a
# filesystem export of this stage, so extracting them never has to load the
# multi-gigabyte image into a Docker daemon first. Kept above `runtime` so the
# default build target is still the image we ship.
FROM scratch AS assets
COPY --from=build /opt/exercism/website/public/assets /

FROM ruby:4.1.0-bookworm AS runtime

ENV RAILS_ENV=production
ENV NODE_ENV=production

# librsvg2-bin provides rsvg-convert, which turns forum SVG uploads into PNGs.
RUN apt-get update && \
    apt-get install -y graphicsmagick libvips42 librsvg2-bin

RUN groupadd -g 2222 exercism-git
RUN usermod -a -G exercism-git root

COPY --from=build /usr/local/bundle /usr/local/bundle

# Puma's Inertia SSR plugin runs vite-ssr/ssr.mjs with Node. The bundle
# includes its dependencies, so Node itself is all it needs.
COPY --from=build /usr/bin/node /usr/bin/node
COPY --from=build /opt/exercism/website /opt/exercism/website

WORKDIR /opt/exercism/website

ENV BUNDLE_PATH=/usr/local/bundle
RUN bundle config set frozen 'true' && \
    bundle config set without 'development test' && \
    bundle config set path "${BUNDLE_PATH}" && \
    bundle check

ENTRYPOINT bin/start_webserver
