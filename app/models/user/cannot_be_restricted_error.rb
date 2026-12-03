class User::CannotBeRestrictedError < StandardError
  def initialize(message = "That user cannot be restricted.")
    super
  end
end
