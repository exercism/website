# The about page (pages/About/Show.tsx)
class Inertia::About < Inertia::Page
  component "About/Show"
  stylesheets :about
  access :public
  canonical_url :about_url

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
