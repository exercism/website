class User::BlockDomain::Create
  include Mandate

  class InvalidDomain < RuntimeError; end

  initialize_with :domain

  def call
    normalized = domain.to_s.strip.downcase.delete_prefix("@")
    raise InvalidDomain, "Enter a domain such as example.com." if normalized.match?(/\s/) || !normalized.include?(".")
    raise InvalidDomain, "#{normalized} is already blocked." if User::BlockDomain.exists?(domain: normalized)

    User::BlockDomain.create!(domain: normalized)
  rescue ActiveRecord::RecordNotUnique
    raise InvalidDomain, "#{normalized} is already blocked."
  end
end
