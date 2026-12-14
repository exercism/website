require "test_helper"

class InertiaChannelTest < ActionCable::Channel::TestCase
  test "a signed-in user can listen to a stream named by the server" do
    thread = create :forum_thread
    stub_connection current_user: create(:user)

    subscribe stream: InertiaRails::LiveStream.signed("inertia:#{thread.to_gid_param}")

    assert subscription.confirmed?
    assert_has_stream "inertia:#{thread.to_gid_param}"
  end

  test "a stream name that the server didn't sign is rejected" do
    stub_connection current_user: create(:user)

    subscribe stream: "inertia:#{create(:forum_thread).to_gid_param}"

    assert subscription.rejected?
  end

  test "a signed-out visitor is rejected" do
    stub_connection current_user: nil

    subscribe stream: InertiaRails::LiveStream.signed("inertia:thread")

    assert subscription.rejected?
  end
end
