require 'test_helper'
require 'recursive-open-struct'

class Payments::TestBase < ActiveSupport::TestCase
  def mock_stripe_customer(id)
    RecursiveOpenStruct.new(
      id:
    )
  end

  def mock_stripe_subscription(id, amount, status: 'active', item_id: SecureRandom.uuid,
                               interval: 'month', product: Exercism.secrets.stripe_recurring_product_id)
    RecursiveOpenStruct.new(
      id:,
      items: {
        data: [
          RecursiveOpenStruct.new(
            id: item_id,
            price: {
              unit_amount: amount,
              product:,
              recurring: {
                interval:
              }
            }
          )
        ]
      },
      status:
    )
  end

  # A new subscription, with its first invoice expanded the way
  # Payments::Stripe::PaymentIntent::CreateForSubscription asks for it.
  def mock_stripe_subscription_with_invoice(payment_intent_id, client_secret)
    RecursiveOpenStruct.new(
      {
        latest_invoice: {
          confirmation_secret: { client_secret: },
          payments: { data: [{ payment: { type: 'payment_intent', payment_intent: payment_intent_id } }] }
        }
      },
      recurse_over_arrays: true
    )
  end

  def mock_stripe_payment(id, amount, receipt_url)
    charge_id = "ch_#{SecureRandom.hex(12)}"
    Stripe::Charge.stubs(:retrieve).with(charge_id).returns(OpenStruct.new(receipt_url:))
    OpenStruct.new(
      id:,
      amount:,
      latest_charge: charge_id
    )
  end

  def mock_stripe_invoice(id, subscription_id, status: 'open', customer: nil)
    RecursiveOpenStruct.new(
      id:,
      parent: subscription_id ? { type: 'subscription_details', subscription_details: { subscription: subscription_id } } : nil,
      status:,
      customer:
    )
  end

  # Payment intents don't link to their invoice, so we find it through the
  # invoice payments. A nil invoice_id means a one-off payment.
  def stub_stripe_invoice_payment(payment_intent_id, invoice_id)
    Stripe::InvoicePayment.stubs(:list).with(
      { payment: { type: 'payment_intent', payment_intent: payment_intent_id }, limit: 1 }
    ).returns(OpenStruct.new(data: invoice_id ? [OpenStruct.new(invoice: invoice_id)] : []))
  end

  def mock_stripe_payment_intent(id, payment_method: nil, customer: nil, status: nil)
    data = RecursiveOpenStruct.new(id:)
    data.payment_method = payment_method if payment_method
    data.customer = customer if customer
    data.status = status if status
    data
  end
end
