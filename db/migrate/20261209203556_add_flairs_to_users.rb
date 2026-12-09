# Postgres stores a constant default without rewriting the table.
#
# On production this is applied by hand:
#
#   ALTER TABLE users ADD COLUMN flairs character varying[] DEFAULT '{}' NOT NULL;
class AddFlairsToUsers < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    add_column :users, :flairs, :string, array: true, null: false, default: []
  end
end
