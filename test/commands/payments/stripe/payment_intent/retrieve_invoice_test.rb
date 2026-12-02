require_relative '../../test_base'

class Payments::Stripe::PaymentIntent::RetrieveInvoiceTest < Payments::TestBase
  test "retrieves the invoice the payment intent paid" do
    payment_intent_id = SecureRandom.uuid
    invoice_id = SecureRandom.uuid
    invoice = mock_stripe_invoice(invoice_id, SecureRandom.uuid)
    stub_stripe_invoice_payment(payment_intent_id, invoice_id)
    Stripe::Invoice.expects(:retrieve).with(invoice_id).returns(invoice)

    assert_equal invoice, Payments::Stripe::PaymentIntent::RetrieveInvoice.(payment_intent_id)
  end

  test "returns nil for a one-off payment" do
    payment_intent_id = SecureRandom.uuid
    stub_stripe_invoice_payment(payment_intent_id, nil)
    Stripe::Invoice.expects(:retrieve).never

    assert_nil Payments::Stripe::PaymentIntent::RetrieveInvoice.(payment_intent_id)
  end
end
