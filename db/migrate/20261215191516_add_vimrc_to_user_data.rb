class AddVimrcToUserData < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    add_column :user_data, :vimrc, :text
  end
end
