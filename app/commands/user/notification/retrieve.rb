class User::Notification::Retrieve
  include Mandate

  def initialize(user,
                 page: 1,
                 per_page: 5,
                 order: nil,
                 category: nil,
                 sorted: true, paginated: true)
    @user = user
    @category = category&.to_sym
    @page = page
    @per_page = per_page
    @order = order&.to_sym

    @sorted = sorted
    @paginated = paginated
  end

  def call
    setup!
    filter!
    sort! if sorted?
    paginate! if paginated?

    @notifications
  end

  private
  attr_reader :user, :page, :per_page, :criteria, :order, :category,
    :track_slug, :exercise_slugs

  %i[sorted paginated].each do |attr|
    define_method("#{attr}?") { instance_variable_get("@#{attr}") }
  end

  def setup!
    @notifications = user.notifications.visible.includes(:track, :exercise)
  end

  # The tabs on the notifications page. General has every notification that
  # the other two don't. Any other category lists them all.
  def filter!
    forum_types = User::Notifications::AboutForum::TYPES
    mentor_types = User::Notification::MENTOR_TYPES

    case category
    when :forum
      @notifications = @notifications.where(type: forum_types)
    when :mentoring
      @notifications = @notifications.where(type: mentor_types)
    when :general
      @notifications = @notifications.where.not(type: forum_types + mentor_types)
    end
  end

  def sort!
    case order
    when :unread_first
      @notifications = @notifications.order(status: :asc, id: :desc)
    else
      @notifications = @notifications.order(id: :desc)
    end
  end

  def paginate!
    @notifications = @notifications.page(page).per(per_page)
  end
end
