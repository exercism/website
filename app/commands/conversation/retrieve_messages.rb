# Some of a conversation's messages, oldest first. With before, it gives the
# messages just before that id, for a reader scrolling up. With after, it
# gives the messages just after it, for a page catching up. Without either,
# it gives the latest.
class Conversation::RetrieveMessages
  include Mandate

  PER_PAGE = 50

  initialize_with :conversation, before: nil, after: nil, limit: PER_PAGE

  def call
    return conversation.messages.where("id > ?", after.to_i).order(:id).limit(limit).to_a if after

    messages = conversation.messages.order(id: :desc).limit(limit)
    messages = messages.where("id < ?", before.to_i) if before
    messages.to_a.reverse
  end
end
