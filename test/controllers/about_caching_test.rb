require "test_helper"

# /about is cached at the Cloudflare edge for anonymous visitors. That is only
# safe, and only works, if the response is the same for everyone and sets no
# cookie, so those are asserted here. cache_public_action! does nothing in the
# test environment, so most of these tests turn that guard off.
class AboutCachingTest < ActionDispatch::IntegrationTest
  test "the page is public, so it opts into public caching" do
    ApplicationController.any_instance.expects(:cache_public_action!).at_least_once

    get about_path
  end

  test "an anonymous visit is public, and sets no cookie" do
    forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    in_production_mode

    get about_path, headers: { "Accept" => "text/html" }

    assert_response :ok
    assert_includes response.headers["Cache-Control"], "public"
    refute_includes response.headers["Cache-Control"], "private"
    assert_includes 300..1200, response.cache_control[:max_age].to_i
    assert_nil response.headers["Set-Cookie"]
  ensure
    ActionController::Base.allow_forgery_protection = forgery_protection
  end

  test "an anonymous visit holds nothing about a user" do
    in_production_mode

    get about_path

    %w[user-id user-handle].each do |name|
      assert_select "meta[name=#{name}]" do |elements|
        assert elements.first["content"].blank?, "#{name} should be empty"
      end
    end
    refute_includes response.body, "csrfToken"
  end

  test "a signed-in visit is not cached" do
    in_production_mode
    sign_in!

    get about_path

    refute_includes response.headers["Cache-Control"], "public"
  end

  test "an Inertia visit is never cached, even though the page is" do
    in_production_mode

    get about_path, headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
  end

  private
  def in_production_mode
    Rails.env.stubs(:test?).returns(false)
    Rails.env.stubs(:development?).returns(false)
  end
end
