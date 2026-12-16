class Task::Create
  include Mandate

  initialize_with :title, items: []

  def call
    ActiveRecord::Base.transaction do
      Task.create!(title:).tap do |task|
        items.each { |item| Task::LinkItem.(task, item) }
      end
    end
  end
end
