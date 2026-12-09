# Takes an image from a composer, such as the forum's, and returns the Markdown
# to embed it. The record that ends up showing the image records a reference to
# it when it is saved (see UsesUploadedImages).
class API::UploadedImagesController < API::BaseController
  rate_limit_for_user :uploaded_images, max: 20, within: 10.minutes

  rescue_from ActiveRecord::RecordInvalid do |e|
    render_400(:failed_validations, errors: e.record.errors.as_json)
  end

  def create
    return render_400(:uploaded_image_missing) if params[:file].blank?
    # Active Storage would read a string as a signed blob id.
    return render_error(422, :uploaded_image_invalid) unless params[:file].is_a?(ActionDispatch::Http::UploadedFile)

    image = UploadedImage::Create.(current_user, params[:file])
    filename = image.file.filename.to_s
    render json: {
      uploaded_image: {
        url: image.url,
        filename:,
        markdown: "![#{filename.tr('[]', '')}](#{image.url})"
      }
    }, status: :created
  end
end
