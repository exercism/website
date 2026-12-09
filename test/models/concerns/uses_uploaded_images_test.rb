require "test_helper"

class UsesUploadedImagesTest < ActiveSupport::TestCase
  # Models with Markdown where people can't add uploaded images, because no
  # composer for them uploads images. If one gets an image upload button, it
  # must include UsesUploadedImages, or the nightly cleanup will delete its
  # images a day after they are uploaded.
  WITHOUT_UPLOADED_IMAGES = {
    "Bootcamp::Project" => "written by staff",
    "Conversation::Message" => "the messages composer has no image uploads",
    "Exercise::Representation" => "mentors' feedback has no image uploads",
    "Forum::PostRevision" => "its post records its images",
    "Mailshot" => "written by staff",
    "Mentor::DiscussionPost" => "the mentoring composer has no image uploads",
    "Mentor::Request" => "the request form has no image uploads",
    "Partner" => "written by staff",
    "Partner::Perk" => "written by staff",
    "ProblemReport" => "the report form has no image uploads",
    "ScratchpadPage" => "the scratchpad has no image uploads",
    "SiteUpdate" => "written by staff",
    "Solution::Comment" => "the comment form has no image uploads"
  }.freeze

  test "every model with Markdown uses uploaded images or is listed as having none" do
    Rails.application.eager_load!
    models = ApplicationRecord.descendants.reject(&:abstract_class?).map(&:base_class).uniq.
      select { |model| model.column_names.any? { |column| column.end_with?("_markdown") } }

    missing = models.reject { |model| model.include?(UsesUploadedImages) || WITHOUT_UPLOADED_IMAGES.key?(model.name) }
    assert_empty missing.map(&:name), "Include UsesUploadedImages in these models, or list them in WITHOUT_UPLOADED_IMAGES"

    listed_but_using = WITHOUT_UPLOADED_IMAGES.keys.select { |name| name.constantize.include?(UsesUploadedImages) }
    assert_empty listed_but_using, "Take these models out of WITHOUT_UPLOADED_IMAGES"
  end

  test "every model that uses uploaded images names its Markdown field" do
    Rails.application.eager_load!
    ApplicationRecord.descendants.select { |model| model.include?(UsesUploadedImages) }.each do |model|
      assert_includes model.column_names, model.uploaded_images_field.to_s, "#{model.name} needs uploaded_images_in"
    end
  end

  test "saving changed Markdown records the images it shows" do
    image = create :uploaded_image
    draft = create :forum_draft

    draft.update!(content_markdown: "![](#{image.url})")

    assert_equal [image], draft.uploaded_images
  end

  test "saving without changing the Markdown leaves the references alone" do
    image = create :uploaded_image
    draft = create :forum_draft, content_markdown: "![](#{image.url})"
    UploadedImage::UpdateReferences.expects(:call).never

    draft.update!(title: "A new title")
  end

  test "destroying the record releases its images" do
    image = create :uploaded_image, unreferenced_at: 3.days.ago
    post = create :forum_post, content_markdown: "![](#{image.url})"

    freeze_time do
      post.destroy!

      assert_empty image.references
      assert_equal Time.current, image.reload.unreferenced_at
    end
  end
end
