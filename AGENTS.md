# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

This file provides specific guidance for AI agents working on the Exercism website codebase. (`CLAUDE.md` is a symlink to this `AGENTS.md`.)

When you learn something new about working in this repo, record it here if it is safe to publish, or in `CLAUDE.local.md` (private and never committed) if it isn't. Never save these learnings to Claude's memory folder, because memories don't load reliably for every session and subagent.

## Big Picture

Exercism Website is a Ruby on Rails app (Ruby 4.0.7) with a React/TypeScript frontend. The two halves meet through server-rendered HAML views that mount React components and pass props as JSON:

- **Backend**: Rails controllers stay thin and delegate business logic to Mandate **commands** in `app/commands/`. Data leaving the app is shaped by **serializers** (`docs/context/serializers.md`). **Assemblers** (`docs/context/assemblers.md`) are only for data that a page and an API endpoint both use.
- **View layer**: HAML templates in `app/views/` render **ViewComponents** (server-side, encapsulated logic, see `docs/context/view-components.md`) and mount **React components** (`app/javascript/components/`, `docs/context/react-components.md`).
- **Frontend**: React/TypeScript in `app/javascript/`, styled with PostCSS + Tailwind (`app/css/`, `tailwind.config.js`), built with esbuild (`app/javascript/esbuild.js`).
- **Routing**: three surfaces: standard user-facing routes, `/api` (Bearer-auth public/CLI/frontend endpoints, `config/routes/api.rb`), and `/spi` (internal AWS Lambda callbacks, no app-level auth, `config/routes/spi.rb`).

## Complete Documentation

For comprehensive documentation about the application architecture, setup, and patterns, see [`docs/context/overview.md`](docs/context/overview.md). The `docs/context/` directory contains detailed documentation on all aspects of the application:

- `overview.md` - Complete application documentation and setup guide
- `running-the-app.md` - Environment setup and development server
- `commands.md` - Mandate command pattern documentation
- `API.md` - API architecture and authentication patterns
- `SPI.md` - Internal service endpoints
- `forum.md` - Exercism's forum and its Inertia pages
- `testing/` - Comprehensive testing patterns and examples
  - `testing/screenshots.md` - Screenshot generation and visual testing with AI analysis
- And more component-specific documentation

**Always reference the relevant docs in `docs/context/` when working on specific features.**

## Essential Commands

**Validation commands:**

- **Tests**: `bin/rails test` (Rails TestUnit with FactoryBot)
- **Linting**: `bin/rubocop -a` (auto-fixes issues)
- **Security**: `bin/brakeman`

**IMPORTANT:** Linting and security checks are run automatically by the git pre-commit hook. For basic changes, you don't need to run these yourself - just let the git hook handle it when you commit. For more complex changes, run tests manually during development, but leave rubocop and brakeman to the git hook. If making front-end changes, run `pnpm test` before committing.

**Development server:**

```bash
./bin/dev  # Preferred - handles all setup automatically
```

**Manual testing:**

```bash
bundle exec rails test              # Ruby tests (about 2 min in parallel)
bundle exec rails test test/system  # System tests (15-20 min)
pnpm test                          # JavaScript tests (2-3 min)
```

**Running a single test (fast feedback loop, preferred over the full suite while iterating):**

```bash
bin/rails test test/commands/user/update_test.rb         # one file
bin/rails test test/commands/user/update_test.rb:42      # one test by line number
pnpm test path/to/Component.test.tsx                     # one JS test file (jest)
pnpm test -t "renders the label"                         # JS tests matching a name
```

You do NOT need to run lint or rubocop on files before committing. These will AUTOMATICALLY happen via a git hook. Running before this just wastes time.

**Asset builds:**

```bash
pnpm build:css && pnpm build       # Build all assets
rm -rf .built-assets/              # Clear asset cache if needed
```

**JavaScript dependencies (pnpm):**

- The repo uses pnpm. `package.json` pins its version, and its settings (overrides, approved build scripts) live in `pnpm-workspace.yaml`. A new worktree needs only `pnpm install`, which takes seconds because pnpm links packages from its shared store.
- pnpm only lets code import packages that `package.json` declares. If you import a package that is only a dependency of another package, add it with `pnpm add`. A worktree inside the main checkout can still find the main checkout's `node_modules`, which hides a missing declaration until CI.
- pnpm refuses to install a dependency whose install or build script hasn't been approved. Add it to `allowBuilds` in `pnpm-workspace.yaml`. Git-hosted packages are approved by their exact commit, so updating one means updating its line too.
- TypeScript is installed twice. `tsc` is TypeScript 7, installed as `@typescript/native`. TypeScript 7 has no JavaScript API, and typescript-eslint needs one, so the `typescript` package is an alias for `@typescript/typescript6`. Keep both until typescript-eslint supports TypeScript 7. Run `pnpm typecheck` to check types. CI runs it, so it must stay at zero errors.

## Code Patterns & Conventions

**Command Pattern (Critical):**

- Business logic goes in `/app/commands/` using Mandate gem
- Controllers delegate to commands: `cmd = User::Update.(user, params)`
- Use `.on_success` and `.on_failure` callbacks in API controllers
- Commands should have short `call` methods that delegate to private methods
- Every command is a Mandate object: it does `include Mandate` and defines `call`. This applies to query logic that only loads data too. Never put a plain Ruby class with class methods under `app/commands/` and treat it as a command.
- Name each command with a leading verb for its operation (`Determine`, `Retrieve`, `Calculate`, `Update`, `Sync`), for example `User::InsidersStatus::DetermineEligibilityStatus` or `User::SetDiscordRoles`.
- Give each command one distinct operation. If a controller needs two things, it calls two commands and composes the results itself. Don't bundle unrelated queries into one command returning a hash.

**Models and commands:**

- A model holds associations, enums, scopes, validations, small callbacks and short predicates, including permission checks such as `editable_by?`.
- Anything with several steps or side effects goes in a command, and so do queries that build lists or lookups.
  When other code calls a method on a model (as moderation calls `moderation_status_changed!`), the method hands over to a command in one line.
- Code has almost no comments.
  Write one only to give a reason the code can't show, such as why something runs under a lock, or that a SQL and a Ruby version of one rule must stay in step.
  Behaviour rules belong in `docs/context/`.

**Testing Patterns:**

- Use FactoryBot: `create :user` for persisted, `build :user` for unsaved
- Minitest framework with helper methods in `test/test_helper.rb`
- System tests use Capybara for browser automation
- See `docs/context/testing/` for detailed patterns
- Never stub `Exercism.config` or `Exercism.s3_client`. Tests use the real config (from the exercism-config gem's `settings/ci.yml` and `local.yml`) and real LocalStack resources, so put real objects with `Exercism.s3_client.put_object` and read them back. A stub would hide a missing setting or bucket that would then break in production. If a setting is missing, add it to exercism/config (`../config/settings/*.yml`) and bump the gem. Some existing tests stub the config. Replace those stubs when you touch them, and don't copy them.
- To run Rails tests in several checkouts or worktrees at the same time, give each run its own `EXERCISM_TEST_SUFFIX`, for example `EXERCISM_TEST_SUFFIX=$(git branch --show-current) bin/rails test test/models/user_test.rb`. The run then uses its own database (`exercism_pg_test_<suffix>`) and its own Redis namespace (`test_<suffix>`), as set up in `lib/test_suffix.rb`. Without the variable, every checkout shares the `exercism_pg_test` database and the `test` Redis namespace, and runs at the same time will break each other with errors such as missing tables, deadlocks or "Table definition has changed".
  - Before each test, `reset_redis!` deletes every key in the run's own Redis namespace. It leaves development's keys and other runs' namespaces alone.
  - Before the first run with a new suffix, create its database with `EXERCISM_TEST_SUFFIX=... bin/rails db:test:prepare`. Use the same command to reset it after switching to a branch with a different schema. Avoid `db:prepare`, because it seeds a new database.
  - The `exercism` Postgres role needs `CREATEDB` to create these databases (`ALTER ROLE exercism CREATEDB;`).
  - Suffixed databases stay until you drop them. List them with `psql -l | grep exercism_pg_test_` and drop old ones with `EXERCISM_TEST_SUFFIX=... RAILS_ENV=test bin/rails db:drop` or `DROP DATABASE`. Parallel runs also leave one database per worker (`exercism_pg_test_<suffix>-<worker>`), and `db:drop` doesn't remove those.
  - Each run puts its S3 objects in LocalStack under its own key prefix (`test/support/s3_key_prefix.rb`). DynamoDB and Sidekiq's Redis database are still shared between runs. Tests queue jobs with the ActiveJob test adapter, so they don't write to Sidekiq's Redis.
- Locally, `bin/rails test` runs the tests in 8 worker processes. Set `PARALLEL_WORKERS` to change the number (`PARALLEL_WORKERS=1` runs everything in one process). Each worker gets its own database, Redis namespace, git cache and S3 key prefix. CI runs each unit test batch in 4 worker processes, and system tests run in one process. If a worker crashes, the run will hang with no CPU use, so stop it and look for the crash in the output.
- Tests that need several real database connections at once (for example, to check for deadlocks) live in `test/concurrency` and use `ConcurrencyHelpers`.
  Run them with `bin/rails test:concurrency`, which gives them their own process and database, because they commit rows that other tests would see.
  Every other test run skips them, and CI runs them in one of its test batches.

**Migrations:**

- Start `change` (or `up` and `down`) with `return if Rails.env.production?`. Production schema changes are applied out of band, so the migration runner must not apply them there.
- Name each migration file with a real full timestamp taken from `date +%Y%m%d%H%M%S`. Never pad the time with zeros (`20260812000000_...`). A zero-padded version looks hand-written, and it will collide with any other hand-written migration from the same day.
- If you change a migration's timestamp after running it locally, update its row in `schema_migrations` and the `version:` line in `db/schema.rb` to match.
- The database is PostgreSQL, so string comparisons and `LIKE` are case-sensitive. Use `ILIKE` for case-insensitive searches, and make a column `t.citext` if lookups and unique indexes on it must ignore case (as for handles, emails and slugs).

**API Architecture:**

- `/api` routes for authenticated public endpoints (CLI, frontend)
- `/spi` routes for internal AWS Lambda services
- Always use Bearer token authentication for API
- Delegate business logic to commands, keep controllers thin

**Forum:**

- Exercism's forum lives in the `Forum` namespace with `forum_` tables, and its pages are Inertia pages. `docs/context/forum.md` describes how it is laid out. Inside that namespace `Thread` means `Forum::Thread`, so write `::Thread` for Ruby's.
- Don't merge the forum while "Before we merge" in `docs/context/forum.md` lists anything. It lists the parts of the new design that have no functionality behind them yet.
- `Forum.moderator?(user)` decides who counts as a forum moderator (seeing the moderators' categories, editing and deleting anyone's posts and threads, marking any thread's resolution). Deleting a forum post or thread removes it (see "Deleting posts and threads" in `docs/context/forum.md`). `Forum::DetermineAudiences.(user)` lists the categories' audiences a user belongs to.
- Search uses Postgres full-text search on the generated `search_vector` columns of `forum_threads` and `forum_posts` (see "Searching" in `docs/context/forum.md`). Its tests run in the normal test transaction.
- `bin/rails forum:seed_dev` replaces the forum's development data with sample threads, and a thread for each check in `FORUM_CHECKS.md`. `bin/rails messages:seed_dev` adds the conversations for its messages checks.

**Uploaded images:**

- An image that someone adds in a composer, such as the forum's, is an `UploadedImage`, with its file in Active Storage. Composers send it to `POST /api/v2/uploaded_images` (`API::UploadedImagesController`, 20 per user in 10 minutes), which returns Markdown that embeds it by URL. `UploadedImage::Create` checks the size and that the content is an accepted image, and turns SVGs into PNGs.
- A model whose Markdown can show these images includes `UsesUploadedImages` and names the field, as in `uploaded_images_in :content_markdown`. Each save that changes the field records the images it shows in `uploaded_image_references`, which has a polymorphic `referencer`. A model can override `uploaded_images_markdown` to count more text, as `Forum::Post` does with its revisions. `test/models/concerns/uses_uploaded_images_test.rb` fails if a model with a `*_markdown` column neither includes the concern nor is listed as having no image uploads.
- Every night, `UploadedImage::DeleteAbandoned` deletes images that nothing has referenced for 24 hours, with their files. A referencer has no foreign key, so delete records with `destroy` where you can. The nightly job also clears references to records deleted without callbacks.
- When an account is reset or deleted, `UploadedImage::ResetUser` moves the user's images that something still shows to the ghost user and destroys the rest. `docs/context/forum.md` covers how the forum uses images, including copying images from other sites (`UploadedImage::FetchRemote`).

**Access levels:**

- `User::Roles` defines three access levels, highest first: `admin?` (anything with personal data or that acts on users), `maintainer_admin?` (running the site and the org) and `maintainer?` (track maintainers). Each level implies the ones below it.
- Guard controllers with `ensure_admin!`, `ensure_maintainer_admin!` or `ensure_maintainer!`. Pick the lowest level that is safe. If a page shows people's details or changes their accounts, it needs `admin`.
- `staff?`, `founder?` and `supermentor?` are labels. They change how someone is shown (profile tags, flair, Insiders eligibility, analytics) and must never be used to grant access.
- Every page for these levels lives under `/admin` (`Admin::` controllers, `layout "admin"`). `Admin::BaseController` requires `maintainer`, and each controller that needs more adds `ensure_maintainer_admin!` or `ensure_admin!`. To add a page to the sidebar and the `/admin` front page, add it to the right group in `ViewComponents::Admin::Nav::GROUPS`.
- Access comes from roles alone. The one check on a person is `ensure_iHiD!` on mailshots, and no new ones should be added.

**Track maintenance status:**

- A track's maintained or unmaintained status lives in the GitHub repo topics on `exercism/<slug>`. Neither the website database nor team membership holds it. The category topics are `wip-track`, `unmaintained`, `maintained`, `maintained-autonomous` and `maintained-solitary`. `community-contributions-paused` is a separate topic with its own throttle.
- The website only reads these topics, in `Track::RetrieveCategories` (GraphQL, cached for a day). `Track#active` is a separate launch flag synced from the track's `config.json`, and has nothing to do with maintenance.
- The "This repo does not currently have dedicated maintainers" and "This is an unmaintained repository" PR comments come from `exercism/github-actions/.github/workflows/ping-cross-track-maintainers-team.yml`, which each track repo calls. That workflow reads only the repo topics and the live `cross-track-maintainers` team membership. Nothing in the website posts these comments.
- Membership of the GitHub `exercism/track-maintainers/<slug>` team defines who maintains a track. The website keeps a copy in `Github::TeamMember`, updated by webhooks (`Github::TeamMember::Create` and `Destroy`) with `SyncTeamMembersJob` as a backfill.
- Nothing keeps the topic in step with team membership, so a track gaining or losing its maintainers won't change its topic. (An automatic sync was proposed in #9289, which was closed unmerged.) To fix a repo by hand, run `gh api repos/exercism/<slug>/topics -X PUT -f names[]=exercism-track -f names[]=maintained`. This needs org owner or repo admin rights, and it replaces every topic on the repo, so include any other topics the repo should keep.

**Internationalization (i18n), active work:**

Hardcoded UI strings are being extracted into i18n. Two parallel systems:

- **Rails/HAML**: keys live in `config/locales/` (organized by area, e.g. `pages/`, `views/`). Reference with the standard `t('...')` / `I18n.t`.
- **React/TypeScript**: keys live in `app/javascript/i18n/en/`, one file **per component**, named after the component's path (e.g. `components-common-Loading.tsx.ts`). Each file `export default`s a nested object; the top comment records the namespace. In components, use `useAppTranslation('<namespace>')` from `@/i18n/useAppTranslation` and call `t('key.path')`. `yarn i18n-generate` (`app/javascript/i18n/generate-index`) regenerates the aggregated `app/javascript/i18n/en/index.ts` from the per-component files, and `yarn i18n-check` validates the namespaces.
- Some areas are intentionally **excluded** from extraction (admin, campaigns, dead mailers). Confirm scope before extracting strings in an unfamiliar area.
- **Translations** live in `exercism/i18n`, read by `lib/translation_repo.rb` from a plain checkout at `<efs_repositories_mount_point>/i18n` (`/opt/exercism/efs/repos/i18n` locally). To see a locale other than English, clone it there: `git clone --depth 1 --single-branch https://github.com/exercism/i18n.git /opt/exercism/efs/repos/i18n`, or run `bin/rails runner 'TranslationRepo::Sync.()'`, which clones and pulls the served locales the way production does. Without it every locale falls back to English.
- **Translating a PR's English:** when iHiD says "add the label" on a PR, he means the `ready-to-translate` label (`gh pr edit <number> --add-label ready-to-translate`). Adding it runs `.github/workflows/i18n-queue.yml`, which opens an issue in `exercism/i18n` asking for the PR's new and changed English to be translated. The `i18n / completeness` check will fail until those translations land, and it re-runs when that issue is closed.
- **Deploying a new locale takes two changes, in this order.** (1) `exercism/i18n`: the locale is in `targets` and, once complete, `productionTargets` in `locales.json`, so the checker and completeness gate hold it. (2) This repo: add it to `served` in `config/i18n.json` and a name to `Locale::Name::NAMES`.
- `config/i18n.json` is the one list of the locales the site serves, along with the public paths a first-time visitor may be moved between and the region/script variants of the multi-variant languages. Rails and the Cloudflare Worker in `cloudflare/locale-redirect/` both read it, and the Worker deploys in the same GitHub Actions run as the site. The Worker's Cloudflare routes live in `exercism/terraform` (`terraform/cloudflare/workers.tf`).

**Inertia pages, active work:**

The site is moving from Turbo, HAML and React islands to Inertia.js, one page at a time. The about page (`AboutController#show`) is the first.

- Vite builds the Inertia bundle, alongside esbuild, which still builds everything else. Its entrypoint is `app/javascript/entrypoints/inertia.tsx`, and `bin/dev` runs its dev server (`bin/vite dev`, port 3036). Tailwind CSS still comes from `pnpm build:css`.
- Each Inertia page is a page object in `app/inertia/`, which knows everything about the page, as the `ReactComponents::*` classes do for the esbuild islands. `app/inertia/` maps to the `Inertia` namespace (see `config/initializers/autoloading.rb`), so `app/inertia/about.rb` defines `Inertia::About`. A page object inherits from `Inertia::Page`. It declares its fixed settings with class macros and defines `props`, and anything else that changes per request, as instance methods. It takes its data in `new`, for example `Inertia::Editor.new(solution)`. The controller only says which page to render: `render inertia_page: Inertia::About.new`. The renderer (`InertiaConcern#render_inertia_page`) hands the page the view context, so a page can call route helpers through `helpers`, for example `helpers.about_url`. To work out a prop only when the response includes it (so a partial reload skips it unless it asks for it), wrap it in `computed { ... }`. A plain lambda won't work, because inertia_rails runs lambda props on the controller. To keep a prop up to date while the page is open, wrap it in `live(record) { ... }`, and call `InertiaRails.broadcast(record)` after each change has committed. The browser then reloads the prop through the page's controller. Name a live prop in camelCase. "Live updates" in `docs/context/forum.md` describes the first page that uses them.

  ```ruby
  class Inertia::About < Inertia::Page
    component "About/Show"
    stylesheets :about
    access :public
    canonical_url :about_url

    def props = { ... }
  end
  ```

- Every page declares `component`, the React page in `app/javascript/pages/Area/Name.tsx` (such as `"About/Show"`). The name is always written out, and never worked out from the class name.
- Every page declares `access :public` (a signed-out visitor can reach it) or `access :private`. There is no default, and a page without one raises when it renders. `access` says who can reach the page and doesn't cache anything. Response headers such as caching belong to the controller, which calls `cache_public_action!` itself (for example `before_action :cache_public_action!` in `AboutController`). The page object answers `public?`.
- `stylesheets :about, :track` names the stylesheets a HAML view would load. The macro exists because the page CSS is still global and shared with Turbo pages. The aim is to move away from it as pages move to CSS modules (and as https://github.com/exercism/website/issues/13215 moves CSS to Vite). New Inertia components should use CSS modules. The layout's head links the page's own CSS and JavaScript chunk (`inertia_page_asset_tags` in `app/helpers/inertia_helper.rb`), so a page rendered on the server first paints with its CSS modules. Without these tags, the page's CSS would arrive only once the entrypoint had run.
- `without_site_chrome` is for a page that fills the window, such as the editor. The layout leaves out the site header and footer.
- `english_canonical` is for a page whose substance reads the same in every locale, such as the forum's posts. As `english_canonical!` does for a HAML view, every locale's copy names the English URL as canonical and has no hreflang alternates.
- To move a page to Inertia, also add its path to `INERTIA_PATHS` in `app/javascript/utils/inertia-paths.ts`, a list of regular expressions for pathnames without a locale prefix (for example `/^\/forum\/threads\/[^/]+$/`). Turbo can't swap in an Inertia page, so a link from a Turbo page to a path in the list is a full page load. The list doesn't need to be perfect. A page missing from it only costs one extra request, because Turbo fetches the page and then reloads it in full, and a wrong entry only costs a full page load where Turbo would have swapped the page in.
- Each page sets its own head tags (title, description, canonical, hreflang alternates, Twitter and Open Graph) by rendering `<PageHead meta={meta} />` from `app/javascript/inertia/PageHead.tsx`. `Inertia::Page` adds the `meta` prop, worked out with the same helpers as `layouts/_page_meta_tags.html.haml`. The title and description come from `<scope>.meta_title` and `<scope>.meta_description` in the locale files. The scope comes from the component, so `"About/Show"` reads `about.show` and `"Tracks/Exercises/Edit"` reads `tracks.exercises.edit`, and `meta_scope "..."` replaces it. If the English locale has no such key, the page gets the HAML layout's default. To interpolate values into both strings, define `meta_params` to return them. `canonical_url :about_url` calls that route helper on each request, and `canonical_url { helpers.track_exercise_url(track, exercise) }` runs the block on the page object. A page can also define `title`, `description`, `canonical_url` or `image_url` as instance methods, and these replace the convention. The Inertia layout renders only the tags every page shares, plus the page's own tags from the server render (`inertia_ssr_head`).
- Props reach React with camelCase keys. If a prop's keys are data, such as file paths, wrap it in `raw_keys` so they keep their names. For translated text, pass `translations("locale.scope")`, which translates each string under the scope with Rails `t()`. Pass links from Rails route helpers.
- Every Inertia page uses `layouts/inertia.html.haml` (the site header and footer, with the Inertia root in place of the `tf-main` frame) and `PageProvider`, which gives each page the React Query client and error boundary. The layout turns Turbo off for the whole page, so every link on it does a full page load. Code can still call `Turbo.visit()` (as `redirectTo` does), so the `turbo:before-visit` handler in `app/javascript/utils/inertia-paths.ts` cancels any Turbo visit from an Inertia page and loads the new page in full. If a page isn't in `INERTIA_PATHS`, Turbo fetches it and then reloads it in full, because the layout adds a `turbo-visit-control` reload tag. If server rendering fails, the page shows a generic spinner until React renders it: the layout puts `.c-inertia-loader` after the Inertia root, CSS shows it only while the root is empty (`app/css/components/inertia-loader.css`), and `PageProvider` removes it once the page has rendered.
- Choose between Inertia's `<Link>` and a plain `<a>` by asking whether the target page has the same layout settings as the current one. The Inertia layout sets the body class, the page's stylesheets and whether the site header and footer show (`without_site_chrome`), and it only does that on a full page load. An Inertia visit swaps the page's content and keeps the rest.
  - Use `<Link>` (or `router.visit`) when the target has the same layout settings. That means the same page with different params (such as the sort and paging links in `pages/Moderation/Users/Index.tsx`), or pages whose page objects share a base class that sets those settings (such as the moderation pages, which inherit from `Inertia::Moderation::Page`, so `components/admin/AdminNav.tsx` links between them with `<Link>`).
  - Use a plain `<a>` for every other link: to a page with different layout settings, and to any page that isn't an Inertia page. For example, a `<Link>` from the editor to another page would keep the editor's settings, so that page would arrive with no header or footer, the wrong body class and the wrong stylesheets.
- The four moderation pages (`app/controllers/moderation`, `app/javascript/pages/Moderation`) render inside the admin section. Their page objects (`app/inertia/moderation/`) inherit from `Inertia::Moderation::Page`, which loads the `admin` stylesheet and adds the sidebar as the `admin_nav` prop (`SerializeAdminNav`). Each React page sets `layout = ModerationLayout`, which wraps `components/admin/AdminLayout.tsx`. Their writes go to `/api/v2/moderation` through `hooks/moderation/use-moderation-action.ts`. `ModeratorsChannel` tells the open pages when something changes (`Moderation::NotifyModerators`), and they reload their props. The props that hit the database are `computed` props, so a partial reload only works out the ones it asks for.
- A page's `layout` must be a component written as a function declaration. Inertia calls an arrow function with the page's props to ask it for a layout, so `layout = (page) => <Layout>{page}</Layout>` breaks.
- The esbuild packs still load on Inertia pages for the header's React widgets, so these pages carry two copies of React.
- Every Inertia page is rendered on the server (SSR), for every visitor, signed in or out. The server renders either the page itself or a skeleton of it. To render a skeleton, the React page renders it until `useHydrated()` (`app/javascript/inertia/useHydrated.ts`) turns true, then renders the real component. To keep browser-only code (such as CodeMirror) out of the SSR bundle, the page loads that component with `lazy` behind `import.meta.env.SSR`. The editor (`pages/Tracks/Exercises/Edit.tsx`, with `EditorSkeleton`) works this way. Code in a page or anything it imports must not touch `window` or `document` when the module loads, only inside effects or event handlers.
- A server-rendered page must render exactly the same markup on the server and in the browser's first render, or React will report a hydration mismatch. The server doesn't know the user's timezone, the browser's language settings, the current time in the browser, the window size or anything in localStorage. To show a value that depends on one of these, render it with `BrowserOnly` from `app/javascript/inertia/BrowserOnly.tsx`, or with `LocalTime` from the same file for a date or time. Both render an empty inline-block box on the server and in the first browser render, then fill it in once the page has hydrated. The box keeps a width in `ch`, sized to the value's usual length (`BrowserOnly` takes it as an optional `width` prop that defaults to `5ch`, and `LocalTime` has one for each named format: `monthYear`, `date`, `dateTime` and `fromNow`), so nothing on the page moves when the value appears. For example, `<LocalTime dateTime={post.postedAt} format="date" />` renders a `<time>` element, and `<BrowserOnly width="6ch">{() => readCount()}</BrowserOnly>` renders a `<span>`. Never call a date formatter, `fromNow` or `Date.now()` directly in a server-rendered page.
  To give an element an id (for `aria-controls` or a label's `htmlFor`), use React's `useId`, which gives the server and the browser the same id.
  A random id, such as one from `uuid`, will differ between the two.
- The server renders each page in the request's locale, so text translated with `useAppTranslation` or the `i18n` module renders on the server, and so do `pageLocale()` and the forum's locale-prefixed links.
  On a full page load, `Inertia::Page` adds an `i18n` prop with the locale and the hash of its frontend catalog, the same version the browser loads from the `exercism-i18n-catalog` meta tag.
  When Rails first works out a catalog's hash, it writes that version to `tmp/i18n/frontend/<locale>/<hash>.json` (`TranslationRepo.ssr_frontend_catalog_path`), and the SSR server reads it from there.
  `app/javascript/inertia/server-render.tsx` keeps one i18next instance per locale, and sets the render's locale, path and instance in `app/javascript/inertia/server-render-state.ts`.
  On the server, code that would read the page's `<meta>` tags or `window.location` reads the request's values from there.
  Text passed as props from Rails `t()` (as `/about` does with `translations`) also renders on the server.
- Writes always go to the API. Inertia is only for GET page visits, so every post, patch, put or delete is a call to `/api/v2` from React, and never `router.post`, `router.patch`, `router.delete` or `useForm` submitting to a Rails page controller. The API already authenticates the user, applies the rate limit and returns errors as JSON, so there is one path for writes. A write through a page controller would need its own handling of Inertia redirects, validation errors and non-Inertia responses, and a failed write can't safely be repeated as a page load the way a failed GET can. ESLint enforces this in `.eslintrc.js`: it rejects `router.post`, `router.put`, `router.patch`, `router.delete`, a non-GET `method` on a visit or a `Link`, and importing `useForm` or `Form` from Inertia. `useHttp` is allowed.
- If an Inertia visit gets a response that isn't an Inertia response (a sign-in redirect, a 404, a 429 or a 5xx), `app/javascript/inertia/page-load-fallback.ts` does a normal page load of the visited URL, so Rails renders the page it would render for that URL. A page doesn't handle these itself. If a live prop's refresh gets one, the page stays as it is, and a 404 sends the `PAGE_GONE_EVENT` event.
- Don't set `prefetch` on an Inertia `<Link>` without deciding to. Prefetching is off unless a link sets it, and every prefetched visit counts toward the 60-requests-a-minute-per-user limit in `UserRateLimitConcern`. ESLint enforces this with a `no-restricted-syntax` rule in `.eslintrc.js` that rejects `prefetch` on a `Link`.
- SSR runs in the website service only. The API service uses the same image and `config/puma.rb`, so its task definition sets `DISABLE_INERTIA_SSR=true`. With that variable set, Puma doesn't start the SSR server, and pages render in the browser without trying to reach it.
- In development the Vite dev server renders SSR pages. In production, Puma's `inertia_ssr` plugin (`config/puma.rb`) runs the Node SSR server built into `vite-ssr/` and restarts it if it dies. If the SSR server fails or takes longer than a second, the page renders in the browser and the failure goes to Sentry.
- When the Vite dev server starts, it writes its port to `tmp/vite-ruby-development.json`, and Rails reads that file to tell whether the dev server is running. If the file is missing, Rails serves the JS built into `public/assets/vite-dev/`, skips SSR and has no hot reload, until `bin/dev` is restarted. Vite refuses to start a second dev server in the same checkout unless it gets `--bypass-lock`. If a second one does start (for example `VITE_RUBY_PORT=3046 bin/vite dev -- --bypass-lock`), it will overwrite the file and delete it when it stops. To try a second Vite dev server, run it in a worktree.

## Git Usage

- **Do not use `git -C <path>`**. Instead, `cd` to the correct directory before running git commands. This avoids issues with worktrees and ensures hooks run in the right context.
- **Never stage with `git add -A` or `git add .`**. Name each file you edited (`git add app/views/foo.haml test/controllers/foo_test.rb`), then check `git diff --cached --stat` before committing, or `git show --stat HEAD` after, and confirm every listed file is one you meant to change. Test runs and asset builds in this repo generate stray files (such as a `bun.lock`), and wide staging would sweep them into the commit.
- **Revise an open PR on its own branch**. When asked to change work in an open, unmerged PR, commit to that PR's branch. A new branch would split one change set across several PRs. Create a new branch only for independent work, or for follow-ups after the PR has merged.

## Sentry

- To resolve a Sentry issue, close its linked GitHub issue in exercism/website with `gh issue close`. Sentry's GitHub integration will then resolve it. Find the GitHub issue by its matching title or the link shown on the Sentry issue.
- Use the Sentry API only to ignore issues, never to resolve them.
- If a Sentry issue has no linked GitHub issue, ask before doing anything with it.

## Writing Style

- Never use em dashes in anything written for this repo, including copy, docs, code comments, commit messages and PR descriptions. They read as a sign of AI-generated text. Split the sentence in two, or use a comma, colon, brackets or a spaced hyphen. Verbatim third-party text (such as copy supplied by a sponsor) is the only exception. Flag it instead of editing it.

## Critical Warnings

**Never cancel long-running operations:**

- `bundle install`: 15-20 minutes (native extensions)
- Full Ruby test suite: about 2 minutes in parallel, 10-15 minutes in one process
- System tests: 15-20 minutes

**Version requirements (exact):**

- Ruby 4.0.7 (will fail with other versions)
- Node.js 20+
- pnpm 12+ (`package.json` pins the exact version)
- PostgreSQL 18

**Required services:**

- Docker (LocalStack)
- Redis, PostgreSQL
- Run `./bin/dev` to start everything

**Ask before starting services or system tests:**

- Never start Docker Desktop or any containers (LocalStack etc.) without explicit permission. If `bin/rails test` fails because they aren't running, commit and push so CI runs the tests, and say that they weren't run locally.
- Don't run system tests (`test/system`, or any Capybara browser test) without asking first. Validate changes with the relevant command, model and controller tests, and leave system tests to CI. The suite takes 15 to 20 minutes, and chromedriver hits a macOS Gatekeeper block ("chromedriver Not Opened") whenever `brew upgrade` installs a new version. To clear the block, run `xattr -d com.apple.quarantine` on the binary under `/opt/homebrew/Caskroom/chromedriver/<version>/chromedriver-mac-arm64/`.

## File Organization

**Key directories:**

- `app/commands/` - Business logic (Mandate pattern)
- `app/controllers/api/` - Public API endpoints
- `app/controllers/spi/` - Internal service endpoints
- `test/` - All test files
- `docs/context/` - Detailed component documentation

**When editing:**

1. Read relevant `docs/context/*.md` files first
2. Follow existing patterns in similar files
3. Use commands for business logic, not controllers
4. Add appropriate tests (see testing docs)
5. Run pre-commit validation commands

## Reference Documentation

- `docs/context/overview.md` - Complete codebase documentation and setup guide
- `docs/context/running-the-app.md` - Environment setup and development server
- `docs/context/commands.md` - Command pattern details
- `docs/context/testing/` - Testing patterns and examples
