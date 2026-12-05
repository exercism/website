# Renders the exercise editor with Inertia, for the student editor
# (Tracks::ExercisesController#edit) and the maintainers' experimental editor
# (Admin::ExperimentalEditorsController#show).
module RenderEditorConcern
  extend ActiveSupport::Concern
  include CrossOriginIsolation

  private
  def render_editor(solution, experimental: false)
    # Cross-origin isolation only comes with a real browser navigation (see
    # CrossOriginIsolation), so an Inertia visit to an isolated editor from
    # another page has to become a full page load.
    return inertia_location(request.original_url) if request.inertia? && cross_origin_isolated?

    editor = AssembleEditor.(solution, experimental:)
    render_inertia "Tracks/Exercises/Edit",
      props: editor.merge(
        local_test_runner: inertia_raw_keys(editor[:local_test_runner]),
        meta: page_meta
      ),
      stylesheets: %w[editor track],
      loader: { partial: "tracks/exercises/editor_skeleton", locals: { editor: } }
  end
end
