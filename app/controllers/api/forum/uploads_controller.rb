class API::Forum::UploadsController < API::Forum::BaseController
  def create
    return render_400(:forum_upload_missing) if params[:file].blank?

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
