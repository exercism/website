class Payments::Stripe::PaymentIntent::CreateForSubscription
  include Mandate

  # The browser confirms the first invoice's payment with the client secret,
  # then reports back with the payment intent's id.
  Result = Data.define(:id, :client_secret)

  initialize_with :customer_id, :amount_in_cents, trigger: nil

  def call
    invoice = Stripe::Subscription.create(**options).latest_invoice

    Result.new(
      id: invoice.payments.data.first.payment.payment_intent,
      client_secret: invoice.confirmation_secret.client_secret
    )
  end

  private
  def options
    {
      customer: customer_id,
      items: [{
        price_data: {
          unit_amount: amount_in_cents,
          currency: 'usd',
          product: Exercism.secrets.stripe_recurring_product_id,
          recurring: {
            interval: 'month'
          }
        }
      }],
      payment_behavior: 'default_incomplete',
      expand: ['latest_invoice.confirmation_secret', 'latest_invoice.payments']
    }.tap do |options|
      options[:metadata] = { trigger: } if trigger
    end
  end
end
