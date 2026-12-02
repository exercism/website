# Returns the invoice that a payment intent paid, or nil for a one-off
# payment. Payment intents don't link to their invoice since the Basil
# API version, so we go through the invoice payments instead.
class Payments::Stripe::PaymentIntent::RetrieveInvoice
  include Mandate

  initialize_with :payment_intent_id

  def call
    return nil unless invoice_payment

    Stripe::Invoice.retrieve(invoice_payment.invoice)
  end

  private
  memoize
  def invoice_payment
    Stripe::InvoicePayment.list({
      payment: { type: 'payment_intent', payment_intent: payment_intent_id },
      limit: 1
    }).data.first
  end
end
