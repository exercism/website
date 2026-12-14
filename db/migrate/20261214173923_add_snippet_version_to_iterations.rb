class AddSnippetVersionToIterations < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    add_column :iterations, :snippet_version, :integer, limit: 2
  end
end
