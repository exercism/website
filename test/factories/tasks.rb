FactoryBot.define do
  factory :task do
    title { "Add the Yacht exercise" }
  end

  factory :task_item do
    task
    item { association :github_issue, :random }
  end
end
