# Renders a thread's title, which is plain text that can hold shortcodes
# (see Markdown::ReplaceShortcodes). "Ship it :rocket: in :lang-ruby:" gives
# escaped HTML with 🚀 and Ruby's icon. With plain_text, it gives
# "Ship it 🚀 in", for the page's <title> and other places that only take text.
class Markdown::ParseForumTitle
  include Mandate

  initialize_with :title, plain_text: false

  def call = Markdown::ReplaceShortcodes.(title, as: plain_text ? :text : :html)
end
