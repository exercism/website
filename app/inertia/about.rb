# The about page (pages/About/Show.tsx)
class Inertia::About < Inertia::Page
  def component = "About/Show"
  def stylesheets = %w[about]
  def ssr? = true

  def page_meta
    {
      title: t("about.show.meta_title"),
      description: t("about.show.meta_description"),
      canonical_url: helpers.about_url
    }
  end

  def props
    {
      copy: translations("about.show"),
      links: { donate: helpers.donate_path, contributing_tasks: helpers.contributing_tasks_path },
      about_nav: {
        copy: translations("components.about_nav"),
        links: {
          about: helpers.about_path,
          impact: helpers.impact_about_path,
          team: helpers.team_about_path,
          individual_supporters: helpers.individual_supporters_about_path,
          partners: helpers.about_partners_path
        }
      }
    }
  end
end
