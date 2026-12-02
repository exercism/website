source 'https://rubygems.org'

ruby '4.0.7'

# Service/framework dependencies
gem 'rails', '~> 7.2.0'
gem 'cssbundling-rails'
gem 'jsbundling-rails'
gem 'vite_rails'
gem 'inertia_rails'
gem 'turbo-rails'
gem 'propshaft', '0.4.0' # Changing this will break stuff. Work needed.
gem 'base64'

gem 'mysql2', '~> 0.5.6'
gem 'pg', '~> 1.5'
gem 'redis', '~> 5.1'
gem 'redis-clustering', '~> 5.1'
gem 'aws-sdk-s3', '~> 1'
gem 'aws-sdk-ecr'
gem 'aws-sdk-cloudfront'
gem 'aws-sdk-sesv2'
gem 'anycable-rails'
gem 'grpc', '>= 1.53.0'
gem 'crawler_detect'

# Serving requests
gem 'puma'
gem 'rack-cors'

# Helper gems for Rails
gem 'bootsnap', '>= 1.4.2', require: false
gem 'sentry-rails'
gem 'sentry-ruby'

# Interaction gems
gem 'rugged'
gem 'rest-client' # http
gem 'octokit' # GitHub

# General-purpose gems
gem 'mandate', '~> 2.0'
gem 'kaminari'
gem 'oj', '~> 3.17'

# Setup dependencies
gem 'exercism-config', '>= 0.138.0'
# gem 'exercism-config', path: '../config'
# exercism-config requires ostruct but doesn't declare it, and Ruby 4 no longer ships it by default.
gem 'ostruct'

# Model-level dependencies
gem 'image_processing', '~> 1.2'
gem 'friendly_id', '~> 5.4.0'
gem 'sidekiq', '~> 7.2'
gem 'sidekiq-failures'
gem 'sidekiq-scheduler'

# View-level Dependencies
gem 'hamlit'
gem 'commonmarker', '3.0.0'
gem 'ansi-to-html'
gem 'public_suffix'
gem 'humanize'

# Authentication
gem 'devise', '~> 5.0'

# Dates, numbers, plural rules and ActiveRecord errors per locale.
# Which of its locales get loaded is decided in config/initializers/locale.rb
gem 'rails-i18n', '~> 7.0'
gem 'doorkeeper', '~> 5.8'

# Omniauth
gem 'omniauth-github'
gem 'omniauth-discord'
gem 'omniauth-rails_csrf_protection'

# Payments
gem 'stripe'
gem 'coinbase_commerce', github: 'exercism/coinbase-commerce-ruby'

# Discourse
gem 'discourse_api'

# Product analytics
gem 'posthog-ruby', require: 'posthog'

# Performance issue Reporting
gem 'skylight'
gem 'bullet'

gem 'listen', '>= 3.0.5', '< 4.0'

# Let's be nice to Windows users
platforms :mingw, :mswin, :x64_mingw, :jruby do
  # Windows does not include zoneinfo files, so bundle the tzinfo-data gem
  gem 'tzinfo-data'
end

group :development, :test do
  #  gem 'pry'
  gem 'byebug', platforms: %i[mri mingw x64_mingw]
  gem 'factory_bot_rails'

  # To avoid polling for changes on Windows MRI, it needs this opt-in gem
  gem 'wdm', '>= 0.1.0' if Gem.win_platform?
end

group :development do
  gem 'haml_lint', require: false
  gem 'solargraph'
  gem 'rubocop', require: false
  gem 'rubocop-rails', require: false
  gem 'rubocop-minitest', require: false
  gem 'rubocop-performance', require: false
  gem 'web-console', '>= 3.3.0'
end

group :test do
  gem 'capybara', '>= 2.15'
  gem 'minitest', '< 6' # minitest 6 breaks Rails 7.1's test runner
  gem 'minitest-retry'
  gem 'mocha'
  gem 'selenium-webdriver'
  gem 'webmock'
  gem 'show_me_the_cookies'

  # Adds assert_template
  gem 'rails-controller-testing'

  # Used for stripe mocking
  gem 'recursive-open-struct'

  # Keeps each EXERCISM_TEST_SUFFIX run's Redis keys apart
  gem 'redis-namespace'
end

gem 'addressable', '~> 2.7'
gem 'mini_magick'

gem 'opensearch-ruby'

gem 'rack-attack', '~> 6.6'

gem 'rubyzip', '~> 3.4'

gem 'toml', '~> 0.3.0'
gem 'ruby-openai'

# json 3 drops the quirks_mode option Rails 7.1's encoder passes
gem 'json', '< 3'

# connection_pool 3 takes keyword arguments only; Rails 7.1's RedisCacheStore passes a hash
gem 'connection_pool', '< 3'
