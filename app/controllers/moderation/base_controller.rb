class Moderation::BaseController < ApplicationController
  before_action :ensure_moderator!

  private
  # Renders a moderation page with Inertia. Each page wraps itself in the admin
  # layout (components/admin/AdminLayout.tsx), which draws the sidebar from admin_nav.
  # The props are lambdas, so a partial reload only works out the ones it asks for.
  def render_moderation_page(component, props: {})
    render_inertia component,
      props: {
        **props,
        admin_nav: -> { SerializeAdminNav.(current_user, controller_path) },
        meta: -> { page_meta }
      },
      stylesheets: %w[admin]
  end
end
