require "test_helper"

module Auth
  class SessionsControllerTest < ActionDispatch::IntegrationTest
    test "redirects to login page on CSRF failure" do
      ActionController::Base.allow_forgery_protection = true

      post user_session_path, params: {
        user: {
          email: "user@exercism.org",
          password: "password"
        }
      }

      assert_redirected_to new_user_session_path
    ensure
      ActionController::Base.allow_forgery_protection = false
    end

    test "signing in from a localised page returns to it without its prefix" do
      create :user, email: "user@exercism.org", password: "password", confirmed_at: Time.current

      get "/hu/users/sign_in", params: { auth_return_to: "/hu/tracks/ruby?foo=bar" }
      post "/hu/users/sign_in", params: { user: { email: "user@exercism.org", password: "password" } }

      assert_redirected_to "/tracks/ruby?foo=bar"
    end

    test "signing in returns to a forum page" do
      create :user, email: "user@exercism.org", password: "password", confirmed_at: Time.current

      get new_user_session_path, params: { auth_return_to: "/forum/t/hello/12?page=2" }
      post user_session_path, params: { user: { email: "user@exercism.org", password: "password" } }

      assert_redirected_to "/forum/t/hello/12?page=2"
    end

    test "a signed-in visitor on the sign-in page goes to the return path" do
      sign_in! create(:user)

      get new_user_session_path, params: { auth_return_to: "/forum/t/hello/12" }

      assert_redirected_to "/forum/t/hello/12"
    end

    test "signing in ignores a return path on another site" do
      create :user, email: "user@exercism.org", password: "password", confirmed_at: Time.current

      get new_user_session_path, params: { auth_return_to: "https://evil.example/forum" }
      post user_session_path, params: { user: { email: "user@exercism.org", password: "password" } }

      refute_includes response.location, "evil.example"
    end

    test "signing in returns to the forum's dev server in development" do
      Rails.env.stubs(:development?).returns(true)
      create :user, email: "user@exercism.org", password: "password", confirmed_at: Time.current
      url = "http://#{host}:3070/forum/t/hello/12"

      get new_user_session_path, params: { auth_return_to: url }
      post user_session_path, params: { user: { email: "user@exercism.org", password: "password" } }

      assert_redirected_to url
    end

    test "signing in from a localised page with nowhere stored lands unprefixed" do
      create :user, email: "user@exercism.org", password: "password", confirmed_at: Time.current

      post "/hu/users/sign_in", params: { user: { email: "user@exercism.org", password: "password" } }

      refute_includes response.location, "/hu"
    end

    test "an account with an oauth password hash is sent back to log in with oauth" do
      create :user, email: "user@exercism.org", encrypted_password: "invalid", provider: "github", confirmed_at: Time.current

      post user_session_path, params: { user: { email: "user@exercism.org", password: "otherpassword" } }

      assert_redirected_to new_user_session_path
      assert_equal "Your account does not have a password. Please use OAuth.", flash[:alert]
    end
  end
end
