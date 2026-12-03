class User::BlockDomain::Create
  include Mandate

  class InvalidDomain < RuntimeError; end

  initialize_with :domain

  def call
    raise InvalidDomain, "Enter a domain such as example.com." if not_a_domain?
    raise InvalidDomain, "#{normalized} is already blocked." if already_blocked?

    User::BlockDomain.create!(domain: normalized)
  rescue ActiveRecord::RecordNotUnique
    raise InvalidDomain, "#{normalized} is already blocked."
  end

  private
  def not_a_domain? = normalized.match?(/\s/) || !normalized.include?(".")
  def already_blocked? = User::BlockDomain.exists?(domain: normalized)

  memoize
  def normalized = domain.to_s.strip.downcase.delete_prefix("@")
end
