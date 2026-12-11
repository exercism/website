# Reads a param that must be one value, for controllers that pass params
# straight to queries and models. A query string can make any param a hash
# (?page[a]=1) or an array (?page[]=1), and JSON can send an object where a
# string goes, which a model would save as Ruby's text for it.
module ScalarParams
  extend ActiveSupport::Concern

  # The largest values Postgres integer and bigint columns hold. A page past
  # MAX_INTEGER would overflow the offset.
  MAX_INTEGER = (2**31) - 1
  MAX_BIGINT = (2**63) - 1

  private
  def string_param(key)
    value = params[key]
    value if value.is_a?(String)
  end

  # A whole number from min up to max, or nil. A bigger number becomes max, so
  # a page or post number past the last one finds the last one, or nothing.
  # JSON sends a number as one, and a query string as text.
  def number_param(key, min: 1, max: MAX_INTEGER)
    value = params[key]
    value = value.to_i if value.is_a?(String) && value.match?(/\A\s*\d+\s*\z/)
    value.clamp(min, max) if value.is_a?(Integer)
  end
end
