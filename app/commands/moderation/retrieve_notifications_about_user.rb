# The notifications about everything a user wrote, of every kind of moderated content.
# Each kind gets its own lookup, joined with UNION ALL, so each one can use the index on the moderated content.
# One query that ORs the kinds together can't use that index, and scans every notification.
class Moderation::RetrieveNotificationsAboutUser
  include Mandate

  initialize_with :user

  def call = User::Notification.from("(#{about_each_kind}) AS #{User::Notification.table_name}")

  private
  def about_each_kind = Moderation.content_classes.map { |klass| about(klass).to_sql }.join(" UNION ALL ")

  def about(klass)
    User::Notification.where(moderated_content_type: klass.polymorphic_name, moderated_content_id: written_by_user(klass))
  end

  def written_by_user(klass) = klass.where(klass.moderation_author_column => user.id).select(:id)
end
