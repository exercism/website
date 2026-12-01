require_relative '../../test_base'

class Payments::Stripe::PaymentIntent::CreateForSubscriptionTest < Payments::TestBase
  test "creates correctly" do
    customer_id = SecureRandom.uuid
    amount_in_cents = 1500

    payment_intent_id = SecureRandom.uuid
    client_secret = SecureRandom.uuid
    stripe_subscription = mock_stripe_subscription_with_invoice(payment_intent_id, client_secret)

    Stripe::Subscription.expects(:create).with(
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
    ).returns(stripe_subscription)

    actual = Payments::Stripe::PaymentIntent::CreateForSubscription.(customer_id, amount_in_cents)
    assert_equal payment_intent_id, actual.id
    assert_equal client_secret, actual.client_secret
  end

  test "stores the trigger in the subscription's metadata" do
    payment_intent_id = SecureRandom.uuid
    client_secret = SecureRandom.uuid
    stripe_subscription = mock_stripe_subscription_with_invoice(payment_intent_id, client_secret)

    Stripe::Subscription.expects(:create).with do |options|
      options[:metadata] == { trigger: "insiders_page" }
    end.returns(stripe_subscription)

    actual = Payments::Stripe::PaymentIntent::CreateForSubscription.(SecureRandom.uuid, 1500, trigger: "insiders_page")
    assert_equal payment_intent_id, actual.id
  end
end
