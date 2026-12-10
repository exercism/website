# The admin sidebar, for the admin pages rendered with Inertia.
# ViewComponents::Admin::Nav renders the same groups as HTML on the other admin pages.
class SerializeAdminNav
  include Mandate

  initialize_with :user, :controller_path

  def call
    {
      overview: {
        title: "Overview",
        icon: "dashboard",
        url: Exercism::Routes.admin_root_path,
        is_selected: controller_path == "admin/dashboard"
      },
      groups: groups.map { |group, items| serialize_group(group, items) }
    }
  end

  private
  def serialize_group(group, items)
    { title: group.title, items: items.map { |item| serialize_item(item) } }
  end

  def serialize_item(item)
    {
      title: item.title,
      icon: item.icon,
      url: item.url,
      is_selected: item.selected?(controller_path),
      is_external: !!item.external,
      count: item.open_count(user)
    }
  end

  def groups = ViewComponents::Admin::Nav.groups_for(user)
end
