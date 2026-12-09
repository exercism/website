# Records exactly which uploads a post or a draft shows, from its text, as
# Discourse does with its upload references. A reference that the text no
# longer has is destroyed, which starts that upload's day of grace (see
# Forum::Upload::DeleteAbandoned).
class Forum::Upload::UpdateReferences
  include Mandate

  initialize_with :target, :text

  def call
    upload_ids = Forum::Upload.in_text(text).ids
    target.upload_references.where.not(upload_id: upload_ids).destroy_all

    new_ids = upload_ids - target.upload_references.pluck(:upload_id)
    # Two saves at once may add the same reference, and the second one is skipped.
    target.upload_references.insert_all(new_ids.map { |upload_id| { upload_id: } }) if new_ids.any?
  end
end
