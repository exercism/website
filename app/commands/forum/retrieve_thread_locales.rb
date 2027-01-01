class Forum::RetrieveThreadLocales
  include Mandate

  def call
    Forum::THREAD_LOCALES.
      map { |code| { code:, name: Forum.locale_name(code) } }.
      sort_by { |locale| locale[:name].downcase }
  end
end
