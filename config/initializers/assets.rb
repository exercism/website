Rails.application.configure do
  config.assets.version = "1.1"
  config.assets.paths << 'app/images'
  config.assets.paths << 'app/fonts'
  config.assets.paths << '.built-assets'
end
