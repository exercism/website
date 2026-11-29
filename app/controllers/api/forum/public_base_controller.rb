# The base for the forum's public endpoints. Each one returns the same body
# to every visitor, so Cloudflare can cache it. It must never carry a
# Set-Cookie header, or Cloudflare will refuse to cache it, which is why the
# session is skipped and the user id cookie is left alone.
#
# Staff-only content has its own URLs (a staff-only thread or category). Those
# URLs only ever get private responses: the content for staff, and a 404 for
# everyone else.
class API::Forum::PublicBaseController < API::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :store_session_variables
  skip_before_action :rate_limit_for_user!
  skip_before_action :ensure_onboarded!
  skip_after_action :set_user_id_cookie, if: :cached_publicly?

  # Forum content is written by people, so it is the same in every locale.
  skip_after_action :set_locale_vary_header

  private
  def cache_publicly!(ttl)
    @cached_publicly = true
    request.session_options[:skip] = true
    # Browser TTL matches edge TTL deliberately: nothing purges these
    # endpoints, so the edge TTL is the floor on staleness anyway.
    expires_in ttl, public: true, "s-maxage": ttl.to_i
  end

  def disable_caching!
    response.headers["Cache-Control"] = "private, no-store"
  end

  # Finds a category from ?category=slug or ?category=parent/slug. A staff-only
  # category is found only for staff, and its response is never cached.
  def use_category!
    return if params[:category].blank?

    @category = ::Forum::Category.from_path(params[:category])
    return render_category_not_found! if @category.nil?
    return if @category.public?

    disable_caching!
    authenticate_user
    render_category_not_found! unless ::Forum.staff?(current_user)
  end

  def render_category_not_found!
    disable_caching!
    render_404(:forum_category_not_found)
  end

  def use_tag!
    return if params[:tag].blank?

    @tag = ::Forum::Tag.find_by(name: params[:tag])
    return if @tag

    disable_caching!
    render_404(:forum_tag_not_found)
  end

  def cached_publicly? = !!@cached_publicly

  def staff_only_content? = !!@category&.staff_only?
end
