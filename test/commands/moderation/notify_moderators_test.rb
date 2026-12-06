require "test_helper"

class Moderation::NotifyModeratorsTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "broadcasts to the moderators' channel" do
    assert_broadcasts(ModeratorsChannel::STREAM, 1) { Moderation::NotifyModerators.() }
  end

  test "waits until the transaction commits" do
    ActiveRecord::Base.transaction do
      Moderation::NotifyModerators.()

      assert_no_broadcasts ModeratorsChannel::STREAM
    end

    assert_broadcasts ModeratorsChannel::STREAM, 1
  end

  test "sends nothing if the transaction rolls back" do
    ActiveRecord::Base.transaction do
      Moderation::NotifyModerators.()

      raise ActiveRecord::Rollback
    end

    assert_no_broadcasts ModeratorsChannel::STREAM
  end
end
