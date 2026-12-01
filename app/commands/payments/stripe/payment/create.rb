# This responds to a new payment that has been made
# and creates a record of it in our database. The actual
# creation of the payment within Stripe happens through
# "payment intents".
class Payments::Stripe::Payment::Create
  class SubscriptionNotCreatedError < RuntimeError
    def initialize
      super "Subscription not yet created. Wait for webhook then try again."
    end
  end

  include Mandate

  initialize_with :user, :stripe_data, subscription: nil

  def call
    Payments::Payment::Create.(user, :stripe, external_id, amount_in_cents, external_receipt_url, subscription:)
  end

  private
  def external_id = stripe_data.id

  def external_receipt_url
    charge = Stripe::Charge.retrieve(stripe_data.latest_charge)
    charge.receipt_url
  end

  def amount_in_cents = stripe_data.amount

  memoize
  def subscription
    return @subscription if @subscription

    invoice = Payments::Stripe::PaymentIntent::RetrieveInvoice.(stripe_data.id)
    subscription_id = invoice&.parent&.subscription_details&.subscription
    return nil unless subscription_id

    begin
      user.subscriptions.find_by!(external_id: subscription_id, provider: :stripe)
    rescue ActiveRecord::RecordNotFound
      raise SubscriptionNotCreatedError
    end
  end
end
