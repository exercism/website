require_relative '../test_base'

class Payments::Stripe::HandleEventTest < Payments::TestBase
  test "handles a succeeded payment intent" do
    payment_intent = OpenStruct.new(id: SecureRandom.uuid)
    event = OpenStruct.new(type: 'payment_intent.succeeded', data: OpenStruct.new(object: payment_intent))

    Payments::Stripe::PaymentIntent::HandleSuccess.expects(:call).with(payment_intent:)

    Payments::Stripe::HandleEvent.(event)
  end

  test "handles the first invoice of a subscription being paid" do
    invoice_id = SecureRandom.uuid
    subscription_id = SecureRandom.uuid
    payment_intent_id = SecureRandom.uuid
    event = mock_invoice_paid_event(invoice_id, 'subscription_create')

    Stripe::Invoice.expects(:retrieve).with({ id: invoice_id, expand: ['payments'] }).returns(
      mock_paid_invoice(subscription_id, payment_intent_id)
    )
    Payments::Stripe::Subscription::HandleCreated.expects(:call).with(subscription_id:, payment_intent_id:)
    Payments::Stripe::PaymentIntent::HandleSuccess.expects(:call).with(id: payment_intent_id)

    Payments::Stripe::HandleEvent.(event)
  end

  test "reads the invoice at our API version whatever the payload shape" do
    invoice_id = SecureRandom.uuid
    subscription_id = SecureRandom.uuid
    payment_intent_id = SecureRandom.uuid

    # An endpoint on an older API version sends these top-level fields,
    # which no longer exist at ours.
    event = mock_invoice_paid_event(invoice_id, 'subscription_create')
    event.data.object['subscription'] = SecureRandom.uuid
    event.data.object['payment_intent'] = SecureRandom.uuid

    Stripe::Invoice.expects(:retrieve).with({ id: invoice_id, expand: ['payments'] }).returns(
      mock_paid_invoice(subscription_id, payment_intent_id)
    )
    Payments::Stripe::Subscription::HandleCreated.expects(:call).with(subscription_id:, payment_intent_id:)
    Payments::Stripe::PaymentIntent::HandleSuccess.expects(:call).with(id: payment_intent_id)

    Payments::Stripe::HandleEvent.(event)
  end

  test "ignores later subscription invoices" do
    event = mock_invoice_paid_event(SecureRandom.uuid, 'subscription_cycle')

    Stripe::Invoice.expects(:retrieve).never
    Payments::Stripe::Subscription::HandleCreated.expects(:call).never
    Payments::Stripe::PaymentIntent::HandleSuccess.expects(:call).never

    Payments::Stripe::HandleEvent.(event)
  end

  private
  def mock_invoice_paid_event(invoice_id, billing_reason)
    invoice = { 'id' => invoice_id, 'object' => 'invoice', 'billing_reason' => billing_reason }
    OpenStruct.new(type: 'invoice.payment_succeeded', data: OpenStruct.new(object: invoice))
  end

  def mock_paid_invoice(subscription_id, payment_intent_id)
    RecursiveOpenStruct.new(
      {
        parent: { type: 'subscription_details', subscription_details: { subscription: subscription_id } },
        payments: {
          data: [
            { status: 'canceled', payment: { type: 'payment_intent', payment_intent: SecureRandom.uuid } },
            { status: 'paid', payment: { type: 'payment_intent', payment_intent: payment_intent_id } }
          ]
        }
      },
      recurse_over_arrays: true
    )
  end
end
