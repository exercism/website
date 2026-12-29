require "test_helper"

class Inertia::PageTest < ActiveSupport::TestCase
  # Stands in for the view context the renderer hands a page
  class ViewContext
    def meta_title = "Exercism"
    # Escapes the title as the real helper does when it adds the count
    def document_title(title) = ActionController::Base.helpers.safe_join(["(3) ", title])
    def meta_description = "The default description"
    def meta_url = "https://exercism.org/test-pages"
    def meta_image_url = "https://exercism.org/og.png"
    def canonical_url_for(url) = url
    def hreflang_alternates_for(_url) = {}
    def test_pages_url = "https://exercism.org/test-pages"
    def request = Struct.new(:inertia?).new(false)
  end

  setup do
    # rubocop:disable Style/FormatStringToken
    I18n.backend.store_translations(:en, test_pages: {
      show: { meta_title: "Test pages", meta_description: "All about %{subject}" },
      other: { meta_title: "Other pages" }
    })
    # rubocop:enable Style/FormatStringToken
  end

  test "macros set the page's component, stylesheets, access and site chrome" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      stylesheets :about, :track
      access :public
      without_site_chrome
    end
    page = page_class.new

    assert_equal "TestPages/Show", page.component
    assert_equal %w[about track], page.stylesheets
    assert_equal :public, page.access
    assert page.public?
    refute page.site_chrome?
  end

  test "a page has no stylesheets and has the site chrome by default" do
    page = Class.new(Inertia::Page) { component "TestPages/Show" }.new

    assert_empty page.stylesheets
    assert page.site_chrome?
  end

  test "a subclass inherits its parent's declarations" do
    parent = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :private
    end
    child = Class.new(parent) { stylesheets :about }

    assert_equal "TestPages/Show", child.new.component
    refute child.new.public?
    assert_empty parent.new.stylesheets
  end

  test "a page without a component raises" do
    assert_raises(Inertia::Page::MissingDeclarationError) { Class.new(Inertia::Page).new.render_in(nil) }
  end

  test "a page without access raises" do
    page = Class.new(Inertia::Page) { component "TestPages/Show" }.new

    error = assert_raises(Inertia::Page::MissingDeclarationError) { page.render_in(nil) }
    assert_includes error.message, "access :public or access :private"
  end

  test "access accepts only :public or :private" do
    assert_raises(ArgumentError) { Class.new(Inertia::Page) { access :protected } }
  end

  test "the title and description come from the component's locale scope" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :public

      def meta_params = { subject: "tests" }
    end

    meta = render(page_class)[:props][:meta]

    assert_equal "Test pages", meta[:title]
    assert_equal "All about tests", meta[:description]
  end

  test "the tab's title starts with the unread notification count" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :public
    end

    meta = render(page_class)[:props][:meta]

    assert_equal "Test pages", meta[:title]
    assert_equal "(3) Test pages", meta[:document_title]
  end

  test "meta_scope replaces the component's locale scope" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :public
      meta_scope "test_pages.other"
    end

    meta = render(page_class)[:props][:meta]

    assert_equal "Other pages", meta[:title]
    assert_equal "The default description", meta[:description]
  end

  test "a page with no meta strings gets the layout's defaults" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Missing"
      access :private
    end

    meta = render(page_class)[:props][:meta]

    assert_equal "Exercism", meta[:title]
    assert_equal "The default description", meta[:description]
    assert_nil meta[:canonical_url]
  end

  test "canonical_url calls a route helper" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :public
      canonical_url :test_pages_url
    end

    assert_equal "https://exercism.org/test-pages", render(page_class)[:props][:meta][:canonical_url]
  end

  test "canonical_url runs a block on the page object" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :public
      canonical_url { "#{helpers.test_pages_url}/#{slug}" }

      def slug = "ruby"
    end

    assert_equal "https://exercism.org/test-pages/ruby", render(page_class)[:props][:meta][:canonical_url]
  end

  test "instance methods replace the meta convention" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :public
      canonical_url :test_pages_url

      def title = "My title"
      def description = "My description"
      def canonical_url = "https://exercism.org/mine"
    end

    meta = render(page_class)[:props][:meta]

    assert_equal "My title", meta[:title]
    assert_equal "My description", meta[:description]
    assert_equal "https://exercism.org/mine", meta[:canonical_url]
  end

  test "the tab's title has no HTML escapes" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :public

      def title = "We're moving off Discourse - what do we keep? <b> & more"
    end

    meta = render(page_class)[:props][:meta]

    assert_equal "(3) We're moving off Discourse - what do we keep? <b> & more", meta[:document_title]
  end

  test "render_in passes the component, props, layout and view data" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      stylesheets :about
      access :public
      without_site_chrome

      def props = { name: "test" }
    end

    rendered = render(page_class)

    assert_equal "TestPages/Show", rendered[:inertia]
    assert_equal "test", rendered[:props][:name]
    assert_equal "inertia", rendered[:layout]
    assert_equal({ stylesheets: %w[about], site_chrome: false }, rendered[:view_data])
  end

  test "a computed prop runs on the page object, and only when it is called" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :private

      attr_reader :calls

      def props = { name: computed { name } }

      private
      def name
        @calls = (@calls || 0) + 1
        "test"
      end
    end
    page = page_class.new
    prop = page.render_in(ViewContext.new)[:props][:name]

    assert_nil page.calls
    # inertia_rails runs a lambda prop on the controller
    assert_equal "test", Object.new.instance_exec(&prop)
    assert_equal 1, page.calls
  end

  test "an optional prop runs on the page object, and only when it is called" do
    page_class = Class.new(Inertia::Page) do
      component "TestPages/Show"
      access :private

      attr_reader :calls

      def props = { name: optional { name } }

      private
      def name
        @calls = (@calls || 0) + 1
        "test"
      end
    end
    page = page_class.new
    prop = page.render_in(ViewContext.new)[:props][:name]

    assert_instance_of InertiaRails::OptionalProp, prop
    assert_nil page.calls
    # inertia_rails runs an optional prop on the controller
    assert_equal "test", prop.(Object.new)
    assert_equal 1, page.calls
  end

  private
  def render(page_class) = page_class.new.render_in(ViewContext.new)
end
