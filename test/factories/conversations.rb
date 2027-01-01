FactoryBot.define do
  # A conversation between the users given, or between two new users.
  # create(:conversation, users: [alice, bob])
  factory :conversation do
    transient do
      users { [create(:user), create(:user)] }
    end

    participants_key { Conversation::DetermineParticipantsKey.(users) }

    after(:create) do |conversation, evaluator|
      evaluator.users.each { |user| conversation.participants.create!(user:) }
    end
  end

  factory :conversation_message, class: "Conversation::Message" do
    conversation
    user { conversation.participants.first&.user || association(:user) }
    content_markdown { "Hello there" }
  end
end
