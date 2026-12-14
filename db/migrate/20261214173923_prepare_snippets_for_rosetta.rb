class PrepareSnippetsForRosetta < ActiveRecord::Migration[7.1]
  def up
    return if Rails.env.production?

    change_column :iterations, :snippet, :text
    change_column :solutions, :snippet, :text
    add_column :iterations, :snippet_version, :integer, limit: 2
  end

  def down
    return if Rails.env.production?

    remove_column :iterations, :snippet_version
    change_column :solutions, :snippet, :string, limit: 1500
    change_column :iterations, :snippet, :string, limit: 1500
  end
end
