class Moderation::RejectContent < Moderation::DecideContent
  private
  def status = :rejected
end
