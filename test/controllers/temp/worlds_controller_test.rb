require "test_helper"

class Temp::WorldsControllerTest < ActionDispatch::IntegrationTest
  test "show renders the worlds page with the playground's URL" do
    get temp_worlds_path

    assert_response :ok
    assert_inertia_component "Temp/Worlds/Show"
    assert_equal "http://localhost:4400", inertia.props[:engineUrl]
  end

  test "show takes another URL for the playground" do
    get temp_worlds_path(engine: "http://localhost:4410")

    assert_equal "http://localhost:4410", inertia.props[:engineUrl]
  end
end
