class Payments::Stripe::ReconcilePayments
  include Mandate

  initialize_with since: 90.days.ago

  def call
    Stripe::PaymentIntent.list({
      limit: 100,
      created: { gte: since.to_i },
      expand: ['data.latest_charge']
    }).auto_paging_each do |payment_intent|
      next unless payment_intent.status == 'succeeded'
      next if existing_payment_ids.include?(payment_intent.id)
      next unless payment_intent.customer

      sync_payment_intent(payment_intent)
    rescue StandardError => e
      Sentry.capture_exception(e)
    end
  end

  private
  def sync_payment_intent(payment_intent)
    user = find_user(payment_intent)
    return unless user

    invoice = Payments::Stripe::PaymentIntent::RetrieveInvoice.(payment_intent.id)
    return unless should_record_payment?(payment_intent, invoice)

    subscription = find_subscription(user, invoice)
    receipt_url = payment_intent.latest_charge&.receipt_url

    Payments::Payment::Create.(
      user, :stripe, payment_intent.id,
      payment_intent.amount, receipt_url,
      subscription:,
      donated_at: Time.at(payment_intent.created).utc,
      send_email: false
    )
  end

  def should_record_payment?(payment_intent, invoice)
    return true if invoice

    # Bootcamp payments were created via Checkout Sessions; donations are not.
    Stripe::Checkout::Session.list({ payment_intent: payment_intent.id }).data.empty?
  rescue StandardError
    true
  end

  def find_user(payment_intent)
    User.with_data.find_by(data: { stripe_customer_id: payment_intent.customer })
  end

  def find_subscription(user, invoice)
    subscription_id = invoice&.parent&.subscription_details&.subscription
    return nil unless subscription_id

    user.subscriptions.find_by(external_id: subscription_id, provider: :stripe)
  end

  memoize
  def existing_payment_ids = Payments::Payment.stripe.pluck(:external_id).to_set
end
