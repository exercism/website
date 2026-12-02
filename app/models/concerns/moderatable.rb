# Include this in a model whose records people can write, such as a forum post.
# The table needs a nullable `held_at` datetime column. While it is set, other
# people see the record as pending moderation.
module Moderatable
  extend ActiveSupport::Concern

  def held? = held_at.present?
  def hold! = update!(held_at: Time.current)
  def release! = update!(held_at: nil)
end
