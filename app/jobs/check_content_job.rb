class CheckContentJob < ApplicationJob
  queue_as :default

  def perform(author, content)
    Moderation::CheckContent.(author, content)
  end
end
