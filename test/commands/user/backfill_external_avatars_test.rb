require "test_helper"

class User::BackfillExternalAvatarsTest < ActiveSupport::TestCase
  test "copies the avatars of users with only an external avatar" do
    external = create :user, :external_avatar_url
    uploaded = create :user, avatar_url: "https://avatars.githubusercontent.com/u/1?v=4"
    none = create :user
    none.avatar.purge

    User::CopyExternalAvatar.expects(:call).with(external, external.attributes['avatar_url'])

    User::BackfillExternalAvatars.()
    assert uploaded.reload.avatar.attached?
  end

  test "starts after the given user" do
    first = create :user, :external_avatar_url
    second = create :user, :external_avatar_url

    User::CopyExternalAvatar.expects(:call).with(second, anything)
    User::CopyExternalAvatar.expects(:call).with(first, anything).never

    User::BackfillExternalAvatars.(after_id: first.id)
  end

  test "carries on after a failure" do
    first = create :user, :external_avatar_url
    second = create :user, :external_avatar_url

    User::CopyExternalAvatar.expects(:call).with(first, anything).raises(OpenURI::HTTPError.new("502", StringIO.new))
    User::CopyExternalAvatar.expects(:call).with(second, anything)

    User::BackfillExternalAvatars.()
  end

  test "queues the next batch after a full one" do
    users = Array.new(3) { create :user, :external_avatar_url }
    User::CopyExternalAvatar.stubs(:call)

    assert_enqueued_with(job: MandateJob, args: [User::BackfillExternalAvatars.name, { after_id: users[1].id, batch_size: 2 }],
      queue: "dribble") do
      User::BackfillExternalAvatars.(batch_size: 2)
    end
  end

  test "stops after a part-full batch" do
    create :user, :external_avatar_url
    User::CopyExternalAvatar.stubs(:call)

    User::BackfillExternalAvatars.()

    assert_no_enqueued_jobs(only: MandateJob)
  end
end
