# The base class for the moderation pages (pages/Moderation). Each page wraps
# itself in the admin layout (components/admin/AdminLayout.tsx), which draws
# the sidebar from admin_nav.
#
# The pages reload their props when ModeratorsChannel says something changed.
# The props that hit the database are computed props, so a partial reload
# only works out the ones it asks for.
class Inertia::Moderation::Page < Inertia::Page
  stylesheets :admin
  access :private

  # The sidebar marks the item for controller_path as selected.
  def initialize(user, controller_path)
    super()

    @user = user
    @controller_path = controller_path
  end

  def props = { admin_nav: computed { SerializeAdminNav.(user, controller_path) } }

  private
  attr_reader :user, :controller_path
end
