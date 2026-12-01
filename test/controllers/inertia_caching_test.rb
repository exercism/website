require "test_helper"

class InertiaCachingTest < ActionDispatch::IntegrationTest
  class TestController < ApplicationController
    skip_before_action :authenticate_user!

    def show
      expires_in 1.hour, public: true, "s-maxage": 1.day
      render_inertia "About/Show", meta_title: "Test"
    end
  end

  test "an Inertia visit is never cached, even when the action asks to be" do
    with_test_route do
      get "/inertia_caching_test", headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

      assert_response :ok
      assert_equal "private, no-store", response.headers["Cache-Control"]
    end
  end

  test "an Inertia visit to /about is never cached" do
    get about_path, headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
  end

  private
  def with_test_route(&)
    with_routing do |routes|
      routes.draw { get "inertia_caching_test", to: "inertia_caching_test/test#show" }
      yield
    end
  end
end
