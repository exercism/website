module InertiaHelper
  # The pages that Turbo must load with a full page load, as JSON for a meta
  # tag in the head (see app/javascript/utils/inertia-paths.ts). The routes
  # don't change while the app runs, so this is worked out once, and in
  # development a code reload starts it again.
  def inertia_paths_json
    InertiaHelper.paths_json
  end

  def self.paths_json
    @paths_json ||= Inertia::ListRoutePaths.().to_json
  end
end
