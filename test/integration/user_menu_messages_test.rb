require "test_helper"

class UserMenuMessagesTest < ActionDispatch::IntegrationTest
  test "the user menu links to messages" do
    sign_in!

    get "/tracks"

    link = messages_html.at_css("a")
    assert_equal conversations_path, link["href"]
    assert_equal "Messages", link.text
    assert_nil link.at_css(".unread-count")
  end

  test "the item shows how many conversations are unread, leaving out muted ones" do
    user = create :user
    sign_in!(user)
    other = create :user
    conversation = create :conversation, users: [user, other]
    2.times { create :conversation_message, conversation:, user: other }
    third = create :user
    group = create :conversation, users: [user, other, third]
    create :conversation_message, conversation: group, user: third
    muted = create :conversation, users: [user, create(:user)]
    create :conversation_message, conversation: muted, user: muted.users.where.not(id: user.id).first
    Conversation::Mute.(muted, user)

    get "/tracks"

    assert_equal "2", messages_html.at_css(".unread-count").text
  end

  private
  def messages_html
    node = Nokogiri::HTML(response.body).at_css("[data-react-id='dropdowns-dropdown']")
    item = JSON.parse(node['data-react-data'])['menu_items'].find { |i| i['className'] == 'opt messages' }
    Nokogiri::HTML.fragment(item.fetch('html'))
  end
end
