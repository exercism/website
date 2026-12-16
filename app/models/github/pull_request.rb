class Github::PullRequest < ApplicationRecord
  extend Mandate::Memoize
  include TracksActivity

  serialize :data, coder: JSON

  enum :state, {
    open: 0,
    closed: 1,
    merged: 2
  }

  has_many :reviews,
    dependent: :destroy,
    inverse_of: :pull_request,
    class_name: "Github::PullRequestReview",
    foreign_key: "github_pull_request_id"

  memoize
  def data = super.deep_symbolize_keys

  def state = super.to_sym

  def github_url = "https://github.com/#{repo}/pull/#{number}"
end
