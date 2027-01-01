# A page for Jiki's editor running Exercism's worlds (pages/Temp/Worlds/Show.tsx).
# It reads the projects from the playground server in the exercism/worlds repo, and runs code through it.
class Inertia::Temp::Worlds < Inertia::Page
  ENGINE_URL = "http://localhost:4400".freeze

  component "Temp/Worlds/Show"
  access :public
  without_site_chrome

  def initialize(engine_url)
    super()

    @engine_url = engine_url.presence || ENGINE_URL
  end

  def props = { engine_url: @engine_url }
end
