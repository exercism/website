# jsbundling-rails and cssbundling-rails install JavaScript dependencies
# before every javascript:build and css:build, so also before
# assets:precompile and test:prepare. They pick a package manager from the
# lockfiles and tools they find, so pin both to pnpm.
#
# The production image build (NODE_ENV=production) needs two extra things:
# - pnpm installs devDependencies even when NODE_ENV=production, so --prod
#   keeps them out of the image.
# - pnpm builds git-hosted dependencies with `npm install`, which skips their
#   own devDependencies (such as rollup) under NODE_ENV=production and then
#   fails, so the install runs with NODE_ENV=development.
module PnpmCommands
  def self.install
    if ENV["NODE_ENV"] == "production"
      "NODE_ENV=development pnpm install --frozen-lockfile --prod"
    else
      "pnpm install"
    end
  end
end

module Jsbundling
  module Tasks
    def install_command = PnpmCommands.install
    def build_command = "pnpm build"
  end
end

module Cssbundling
  module Tasks
    def install_command = PnpmCommands.install
    def build_command = "pnpm build:css"
  end
end
