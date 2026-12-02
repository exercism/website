class CheckContentJob < ApplicationJob
  queue_as :default

  def perform(content)
    Moderation::CheckContent.(content)
  end
end
