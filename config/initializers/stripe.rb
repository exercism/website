require 'stripe'

Stripe.api_key = Exercism.secrets.stripe_secret_key
Stripe.api_version = '2026-11-18.endive'
