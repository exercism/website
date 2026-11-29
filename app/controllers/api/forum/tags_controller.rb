class API::Forum::TagsController < API::Forum::PublicBaseController
  def index
    tags = ::Forum::Tag.where("threads_count > 0").order(threads_count: :desc, name: :asc)

    cache_publicly!(TTL)
    render json: { tags: ::Forum::SerializeTags.(tags) }
  end

  TTL = 5.minutes
  private_constant :TTL
end
