class Github::IssueLabel::CreateOrUpdate
  include Mandate

  initialize_with :issue, :label

  def call
    ::Github::IssueLabel.find_create_or_find_by!(issue:, name: label)
  end
end
