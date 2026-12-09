module MarkdownEditorHelpers
  def fill_in_editor(text, within: "")
    wait_for_editor_to_load(within)
    execute_script("document.querySelector('#{within} .CodeMirror').CodeMirror.setValue('#{text}')")
  end

  def assert_editor_text(expected)
    wait_for_editor_to_load
    actual = evaluate_script("document.querySelector('.CodeMirror').CodeMirror.getValue()")

    assert_equal expected, actual
  end

  # CodeMirror adds the .CodeMirror element when the editor starts, so
  # waiting for it means the script can reach the editor. A fixed sleep was
  # sometimes too short on CI.
  def wait_for_editor_to_load(within = "") = first("#{within} .CodeMirror".strip, visible: :all)

  def open_editor = find(".c-markdown-editor").click
end
