class AddTitleHTMLToForumThreads < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    add_column :forum_threads, :title_html, :text

    # Development's threads, which existed before titles were rendered.
    Forum::Thread.reset_column_information
    Forum::Thread.where(title_html: nil).find_each do |thread|
      thread.update_column(:title_html, Markdown::ParseForumTitle.(thread.title))
    end
  end

  def down
    return if Rails.env.production?

    remove_column :forum_threads, :title_html
  end
end
