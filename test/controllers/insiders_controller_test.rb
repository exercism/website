require "test_helper"

class InsidersControllerTest < ActionDispatch::IntegrationTest
  test "show: renders every benefit from the English catalog for a non-insider" do
    get insiders_path

    assert_response :success
    InsidersController::FEATURES.each do |feature|
      assert_select ".features .feature h4", I18n.t("insiders.external.features.#{feature[:key]}.title")
      assert_select ".features .feature p", I18n.t("insiders.external.features.#{feature[:key]}.description")
    end
  end

  test "show: renders the benefits in the visitor's locale for a non-insider" do
    features = { dark_mode: { title: "Sötét mód", description: "Sötét téma leírása" } }
    catalog = { insiders: { external: { features: } } }

    with_published_translations(hu: { backend: catalog }) do
      get "/hu/insiders"
    end

    assert_response :success
    assert_select ".features .feature h4", "Sötét mód"
    assert_select ".features .feature p", "Sötét téma leírása"
  end

  test "join: redirects old links to the insiders page" do
    get "/insiders/join?return_to=/tracks/ruby/exercises/bob/edit&trigger=assistant_upsell_modal"

    assert_response :moved_permanently
    assert_redirected_to insiders_url
  end

  test "join: keeps the locale when it redirects" do
    get "/hu/insiders/join"

    assert_response :moved_permanently
    assert_redirected_to insiders_url(locale: "hu")
  end

  test "payment_pending: sends the user to the insiders page afterwards" do
    sign_in!(create(:user))

    get payment_pending_insiders_path

    assert_response :success
    assert_select ".c-react-wrapper-insiders-payment-pending[data-react-data*=?]",
      "\"insiders_redirect_path\":\"/insiders\""
  end
end
