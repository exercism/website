class Moderation::ApproveContent < Moderation::DecideContent
  def call
    super
    Moderation::ReleaseNotifications.(content)
  end

  private
  def status = :approved
end
