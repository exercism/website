class API::Forum::UploadsController < API::Forum::BaseController
  rate_limit_for_user :forum_uploads, max: 20, within: 10.minutes

  def create
    return render_400(:forum_upload_missing) if params[:file].blank?
    # Active Storage would read a string as a signed blob id.
    return render_error(422, :forum_upload_invalid) unless params[:file].is_a?(ActionDispatch::Http::UploadedFile)

    upload = ::Forum::Upload::Create.(current_user, params[:file])
    filename = upload.file.filename.to_s
    render json: {
      upload: {
        url: upload.url,
        filename:,
        markdown: "![#{filename.tr('[]', '')}](#{upload.url})"
      }
    }, status: :created
  end
end
