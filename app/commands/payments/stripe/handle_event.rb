class Payments::Stripe::HandleEvent
  include Mandate

  initialize_with :event

  def call
    case event.type
    when 'payment_intent.succeeded'
      Payments::Stripe::PaymentIntent::HandleSuccess.(payment_intent: event.data.object)
    when 'invoice.payment_failed'
      Payments::Stripe::PaymentIntent::HandleInvoiceFailure.(invoice: event.data.object)
    when 'invoice.payment_succeeded'
      handle_invoice_paid!
    end
  end

  private
  def handle_invoice_paid!
    return unless event.data.object['billing_reason'] == 'subscription_create'

    subscription_id = invoice.parent&.subscription_details&.subscription
    payment_intent_id = invoice.payments.data.find { |payment| payment.status == 'paid' }&.payment&.payment_intent
    return unless subscription_id && payment_intent_id

    Payments::Stripe::Subscription::HandleCreated.(subscription_id:, payment_intent_id:)

    # The invoice is paid by now, so record the subscription in case
    # it wasn't recorded when the payment intent succeeded.
    Payments::Stripe::PaymentIntent::HandleSuccess.(id: payment_intent_id)
  end

  # A webhook payload is shaped by the API version of its endpoint in the
  # Stripe dashboard, so read the invoice again at the version we use.
  memoize
  def invoice = Stripe::Invoice.retrieve({ id: event.data.object['id'], expand: ['payments'] })
end
