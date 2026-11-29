require "test_helper"

class User::DetermineAuthReturnLocationTest < ActiveSupport::TestCase
  FakeRequest = Struct.new(:host, :port)

  test "keeps paths on Exercism" do
    assert_equal "/forum/t/hello/12", determine("/forum/t/hello/12")
    assert_equal "/forum/search?q=ruby#top", determine("/forum/search?q=ruby#top")
  end

  test "turns full URLs on this host into paths" do
    assert_equal "/forum/t/hello/12", determine("https://exercism.org/forum/t/hello/12")
  end

  test "rejects other sites" do
    assert_nil determine("https://evil.example/forum")
    assert_nil determine("//evil.example/forum")
    assert_nil determine("/\\evil.example/forum")
    assert_nil determine("javascript:alert(1)")
    assert_nil determine("forum/t/hello")
    assert_nil determine("")
    assert_nil determine(nil)
  end

  test "rejects another port outside development" do
    assert_nil determine("https://exercism.org:8443/forum")
  end

  test "keeps another port on this host in development" do
    Rails.env.stubs(:development?).returns(true)
    request = FakeRequest.new("local.exercism.io", 3020)

    assert_equal "http://local.exercism.io:3070/forum/t/hello/12",
      User::DetermineAuthReturnLocation.("http://local.exercism.io:3070/forum/t/hello/12", request)
    assert_equal "/forum", User::DetermineAuthReturnLocation.("http://local.exercism.io:3020/forum", request)
    assert_nil User::DetermineAuthReturnLocation.("http://evil.example:3070/forum", request)
  end

  private
  def determine(location)
    User::DetermineAuthReturnLocation.(location, FakeRequest.new("exercism.org", 443))
  end
end
