# Links a GitHub issue, a GitHub pull request or a forum thread to a task. An
# item belongs to one task at most.
class TaskItem < ApplicationRecord
  TYPES = {
    "github_issue" => "Github::Issue",
    "github_pull_request" => "Github::PullRequest",
    "forum_thread" => "Forum::Thread"
  }.freeze

  belongs_to :task, inverse_of: :task_items
  belongs_to :item, polymorphic: true

  validates :item_type, inclusion: { in: TYPES.values }

  # The links to items the user could open themselves. Each person sees only
  # those, so a task with none of them is hidden from them. The website doesn't
  # know who can open a private repo, so items in private repos are hidden
  # from everyone on the page.
  scope :visible_to, lambda { |user|
    for_items(
      Github::Issue.where(private_repo: false),
      Github::PullRequest.where(private_repo: false),
      Forum::Thread.visible_to(user)
    )
  }

  # The links to the records in any of the relations, such as
  # for_items(Github::Issue.where(repo:), Github::PullRequest.where(repo:))
  scope :for_items, lambda { |*relations|
    relations.map { |relation| where(item_type: relation.klass.name, item_id: relation.select(:id)) }.reduce(:or)
  }

  # Finds an issue, pull request or thread from the type and id that the API
  # uses, such as ("github_issue", 12).
  def self.find_record(type, id)
    TYPES[type.to_s]&.constantize&.find_by(id:)
  end

  def self.type_for(record) = TYPES.key(record.class.name)
end
