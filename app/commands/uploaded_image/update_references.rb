# Records exactly which uploaded images a record shows, from its Markdown, as
# Discourse does with its upload references. A reference that the text no
# longer has is destroyed, which starts that image's day of grace (see
# UploadedImage::DeleteAbandoned).
class UploadedImage::UpdateReferences
  include Mandate

  initialize_with :referencer, :text

  def call
    image_ids = UploadedImage.in_text(text).ids
    references.where.not(uploaded_image_id: image_ids).destroy_all

    new_ids = image_ids - references.pluck(:uploaded_image_id)
    # Two saves at once may add the same reference, and the second one is skipped.
    references.insert_all(new_ids.map { |uploaded_image_id| { uploaded_image_id: } }) if new_ids.any?
  end

  private
  def references = referencer.uploaded_image_references
end
