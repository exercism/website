# A piece of work across Exercism's GitHub issues, pull requests and forum
# threads. Only exercism-agent creates tasks and says who they are waiting on.
# See docs/context/tasks.md.
class Task < ApplicationRecord
  class UnknownPeopleError < RuntimeError
    attr_reader :names

    def initialize(names)
      @names = names
      super(names.join(", "))
    end
  end

  has_many :task_items, class_name: "TaskItem", inverse_of: :task, dependent: :delete_all
  has_many :people, class_name: "TaskPerson", inverse_of: :task, dependent: :delete_all
  has_many :watches, class_name: "TaskWatch", inverse_of: :task, dependent: :delete_all

  has_many :waiting_on_people, -> { waiting_on }, class_name: "TaskPerson", inverse_of: :task # rubocop:disable Rails/HasManyOrHasOneDependent
  has_many :contributor_people, -> { contributor }, class_name: "TaskPerson", inverse_of: :task # rubocop:disable Rails/HasManyOrHasOneDependent
  has_many :waiting_on, through: :waiting_on_people, source: :user
  has_many :contributors, through: :contributor_people, source: :user

  validates :title, presence: true, length: { maximum: 255 }

  before_create do
    self.uuid = SecureRandom.compact_uuid if uuid.blank?
  end

  def to_param = uuid

  # The linked issues, pull requests and threads, leaving out any whose record
  # no longer exists.
  def items = task_items.includes(:item).map(&:item).compact
end
