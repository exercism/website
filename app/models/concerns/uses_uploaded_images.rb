# For a model with Markdown that can show uploaded images. Every save that
# changes the Markdown records which images it shows, so that the nightly
# cleanup keeps them (see UploadedImage::DeleteAbandoned). For example:
#
#   include UsesUploadedImages
#   uploaded_images_in :content_markdown
#
# A model can override uploaded_images_markdown to count more text, as
# Forum::Post does with its revisions.
module UsesUploadedImages
  extend ActiveSupport::Concern

  included do
    class_attribute :uploaded_images_field, instance_writer: false

    # Destroying a reference starts its image's day of grace, so the
    # references are destroyed one by one.
    has_many :uploaded_image_references, class_name: "UploadedImage::Reference", as: :referencer,
      inverse_of: :referencer, dependent: :destroy
    has_many :uploaded_images, through: :uploaded_image_references
  end

  class_methods do
    def uploaded_images_in(field)
      self.uploaded_images_field = field
      after_save :update_uploaded_image_references, if: :"saved_change_to_#{field}?"
    end
  end

  def update_uploaded_image_references = UploadedImage::UpdateReferences.(self, uploaded_images_markdown)

  def uploaded_images_markdown = self[uploaded_images_field]
end
