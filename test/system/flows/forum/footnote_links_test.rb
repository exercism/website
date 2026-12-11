require "application_system_test_case"

# The browser's own jump moves a footnote's target to the top of the window,
# even when it was already on screen, which loses the reader's place. These
# tests check that the page moves only when it must, and only as far as it
# takes to show the target, in the post the link was clicked in.
module Flows
  module Forum
    class FootnoteLinksTest < ApplicationSystemTestCase
      FILLER = (1..25).map { |n| "Paragraph #{n}, which takes up some room on the page." }.join("\n\n")

      setup do
        @thread = create :forum_thread, title: "Footnotes everywhere"
        create :forum_post, thread: @thread, content_markdown: "A short opening post.[^1]\n\n[^1]: The opening note."
        create :forum_post, thread: @thread, content_markdown: "A long reply.[^1]\n\n#{FILLER}\n\n[^1]: The reply's note."
        create :forum_post, thread: @thread, content_markdown: "The last post.\n\n#{FILLER}"
      end

      test "a footnote already on screen is highlighted without moving the page" do
        use_capybara_host do
          visit_thread

          scroll_before = scroll_y
          find("#post-1 sup a").click

          assert_current_path(/#user-content-\h{8}-fn-1\z/, url: true)
          assert_equal scroll_before, scroll_y
          assert_css "#post-1 li[id$='-fn-1'][class*='footnoteJumped']"

          find("#post-1 a[href$='-fnref-1']").click

          assert_current_path(/#user-content-\h{8}-fnref-1\z/, url: true)
          assert_equal scroll_before, scroll_y
          assert_css "#post-1 sup[class*='footnoteJumped']"
        end
      end

      test "a footnote off screen is brought just into view, and the back link returns to the number" do
        use_capybara_host do
          visit_thread
          execute_script("document.querySelector('#post-2').scrollIntoView({ block: 'start' })")

          find("#post-2 sup a").click

          note = "#post-2 li[id$='-fn-1']"
          assert_current_path(/-fn-1\z/, url: true)
          assert_in_view note
          # The note sits at the bottom of the window, not the top.
          assert_operator rect(note)["top"], :>, window_height / 2
          assert_css "#{note}[class*='footnoteJumped']"
          assert_no_css "#post-1 [class*='footnoteJumped']"

          find("#post-2 a[href$='-fnref-1']").click

          assert_current_path(/-fnref-1\z/, url: true)
          assert_in_view "#post-2 sup"
          assert_css "#post-2 sup[class*='footnoteJumped']"
        end
      end

      test "footnote links work after an Inertia visit to the thread" do
        use_capybara_host do
          visit forum_root_path
          find("a[href*='/forum/t/#{@thread.slug}/#{@thread.id}']").click
          assert_css "#post-3"
          reduce_motion

          find("#post-2 sup a").click

          assert_css "#post-2 li[id$='-fn-1'][class*='footnoteJumped']"
          assert_in_view "#post-2 li[id$='-fn-1']"
        end
      end

      private
      def visit_thread
        visit forum_thread_path(@thread.slug, @thread)
        assert_css "#post-3"
        reduce_motion
      end

      # The page scrolls at once, so the tests can read where it ends up.
      def reduce_motion
        page.driver.browser.execute_cdp("Emulation.setEmulatedMedia",
          features: [{ name: "prefers-reduced-motion", value: "reduce" }])
      end

      def scroll_y = evaluate_script("window.scrollY")
      def window_height = evaluate_script("window.innerHeight")
      def rect(selector) = evaluate_script("document.querySelector(#{selector.to_json}).getBoundingClientRect().toJSON()")

      def assert_in_view(selector)
        box = rect(selector)
        assert_operator box["top"], :>=, 0
        assert_operator box["bottom"], :<=, window_height
      end
    end
  end
end
