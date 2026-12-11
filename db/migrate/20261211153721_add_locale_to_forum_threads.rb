class AddLocaleToForumThreads < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    # The language a Translation thread is about, such as "pt-BR".
    add_column :forum_threads, :locale, :string

    add_column :forum_drafts, :locale, :string
  end
end
