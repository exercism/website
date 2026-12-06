# The page objects in app/inertia are named Inertia::About, Inertia::Editor
# and so on, so the folder maps to the Inertia namespace. Rails would
# otherwise treat app/inertia as a root for top-level constants, and
# app/inertia/editor.rb would have to define Editor.
module Inertia; end
Rails.autoloaders.main.push_dir(Rails.root.join("app", "inertia"), namespace: Inertia)
