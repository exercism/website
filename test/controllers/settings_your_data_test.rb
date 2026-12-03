require "test_helper"

class SettingsYourDataTest < ActionDispatch::IntegrationTest
  test "bootcamp attendees see the page and the nav link" do
    sign_in!(create(:user, bootcamp_attendee: true))

    get your_data_settings_path

    assert_response :ok
    assert_select "h1", "Your Data"
    assert_select "button", "Download Bootcamp Data"
  end

  test "the nav link only shows for bootcamp attendees" do
    sign_in!(create(:user))
    get settings_path
    assert_select "nav.settings-nav a", text: "Your Data", count: 0

    sign_in!(create(:user, bootcamp_attendee: true))
    get settings_path
    assert_select "nav.settings-nav a", text: "Your Data", count: 1
  end

  test "other users are redirected away" do
    sign_in!(create(:user))

    get your_data_settings_path
    assert_redirected_to settings_path

    get download_bootcamp_data_settings_path
    assert_redirected_to settings_path
  end

  test "download sends the zip" do
    user = create :user, bootcamp_attendee: true
    solution = create(:bootcamp_solution, user:)
    create(:bootcamp_submission, solution:, code: "my code")
    Bootcamp::Exercise.any_instance.stubs(:language).returns("jikiscript")
    sign_in!(user)

    get download_bootcamp_data_settings_path

    assert_response :ok
    assert_equal "application/zip", response.media_type
    assert_match "bootcamp-data.zip", response.headers["Content-Disposition"]
    entries = Zip::File.open_buffer(StringIO.new(response.body)).map(&:name)
    assert_equal ["#{solution.exercise.project.slug}/#{solution.exercise.slug}.jiki"], entries
  end
end
