module MarkdownEditorHelpers
  def fill_in_editor(text, within: "")
    wait_for_editor_to_load(within:)
    execute_script("document.querySelector('#{within} .CodeMirror').CodeMirror.setValue('#{text}')")
  end

  def assert_editor_text(expected, within: "")
    wait_for_editor_to_load(within:)

    page.document.synchronize do
      actual = evaluate_script("document.querySelector('#{within} .CodeMirror').CodeMirror.getValue()")
      next if actual == expected

      raise Capybara::ExpectationNotMet, "Expected the editor to contain #{expected.inspect}, not #{actual.inspect}"
    end
  end

  def wait_for_editor_to_load(within: "")
    page.document.assert_selector(:css, "#{within} .CodeMirror", visible: :all)
  end

  def open_editor = find(".c-markdown-editor").click
end
