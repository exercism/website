# The base class for the private messages pages (pages/Conversations). Only
# the people in a conversation can see it, so every page is private.
class Inertia::Conversations::Page < Inertia::Page
  access :private

  def initialize(user)
    super()

    @user = user
  end

  def props = { copy: translations("conversations.copy") }

  private
  attr_reader :user
end
