InertiaRails.configure do |config|
  # Inertia.js v3 reads the first page from a <script> element.
  config.use_script_element_for_initial_page = true

  # Send the empty errors hash, as the Inertia protocol (and InertiaRails 4.0) does.
  config.always_include_errors_hash = true

  # When a deploy changes the Vite build, Inertia reloads the whole page, so
  # old and new JavaScript never run together. This is worked out once at boot,
  # because ViteRuby.digest reads every file under app/javascript.
  config.version = ViteRuby.digest

  # Props reach React with camelCase keys, as the esbuild islands do via humps.
  config.prop_transformer = lambda do |props:|
    props.deep_transform_keys { |key| key.to_s.camelize(:lower) }
  end
end
