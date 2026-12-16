require_relative './base_test_case'

class Webhooks::ActivityUpdatesControllerTest < Webhooks::BaseTestCase
  test "returns 403 when the signature is invalid" do
    payload = { action: "created", issue: { number: 5 }, comment: {}, repository: { full_name: "exercism/ruby" } }
    invalid_headers = headers(payload, event: "issue_comment")
    invalid_headers['HTTP_X_HUB_SIGNATURE_256'] = "invalid_signature"

    post webhooks_activity_updates_path, headers: invalid_headers, as: :json, params: payload

    assert_response :forbidden
  end

  test "records a comment on an issue" do
    freeze_time do
      payload = {
        action: "created",
        issue: { number: 5, node_id: "I_1" },
        comment: { created_at: "2026-12-01T10:00:00Z" },
        repository: { full_name: "exercism/ruby" }
      }
      Webhooks::ProcessActivityUpdate.expects(:call).with(
        event: "issue_comment", action: "created", repo: "exercism/ruby", number: 5, pull_request: false,
        occurred_at: Time.utc(2026, 12, 1, 10), received_at: Time.current
      )

      post webhooks_activity_updates_path, headers: headers(payload, event: "issue_comment"), as: :json, params: payload

      assert_response :no_content
    end
  end

  test "records a comment on a pull request" do
    freeze_time do
      payload = {
        action: "created",
        issue: { number: 5, pull_request: { url: "https://api.github.com/repos/exercism/ruby/pulls/5" } },
        comment: { created_at: "2026-12-01T10:00:00Z" },
        repository: { full_name: "exercism/ruby" }
      }
      Webhooks::ProcessActivityUpdate.expects(:call).with(
        event: "issue_comment", action: "created", repo: "exercism/ruby", number: 5, pull_request: true,
        occurred_at: Time.utc(2026, 12, 1, 10), received_at: Time.current
      )

      post webhooks_activity_updates_path, headers: headers(payload, event: "issue_comment"), as: :json, params: payload
    end
  end

  test "records a submitted review at its own time" do
    freeze_time do
      payload = {
        action: "submitted",
        pull_request: { number: 7 },
        review: { submitted_at: "2026-12-01T10:00:00Z" },
        repository: { full_name: "exercism/ruby" }
      }
      Webhooks::ProcessActivityUpdate.expects(:call).with(
        event: "pull_request_review", action: "submitted", repo: "exercism/ruby", number: 7, pull_request: true,
        occurred_at: Time.utc(2026, 12, 1, 10), received_at: Time.current
      )

      post webhooks_activity_updates_path, headers: headers(payload, event: "pull_request_review"), as: :json,
        params: payload
    end
  end

  test "records a dismissed review at the time received" do
    freeze_time do
      payload = {
        action: "dismissed",
        pull_request: { number: 7 },
        review: { submitted_at: "2026-12-01T10:00:00Z" },
        repository: { full_name: "exercism/ruby" }
      }
      Webhooks::ProcessActivityUpdate.expects(:call).with(
        event: "pull_request_review", action: "dismissed", repo: "exercism/ruby", number: 7, pull_request: true,
        occurred_at: nil, received_at: Time.current
      )

      post webhooks_activity_updates_path, headers: headers(payload, event: "pull_request_review"), as: :json,
        params: payload
    end
  end

  test "records a review comment" do
    freeze_time do
      payload = {
        action: "created",
        pull_request: { number: 7 },
        comment: { created_at: "2026-12-01T10:00:00Z" },
        repository: { full_name: "exercism/ruby" }
      }
      Webhooks::ProcessActivityUpdate.expects(:call).with(
        event: "pull_request_review_comment", action: "created", repo: "exercism/ruby", number: 7, pull_request: true,
        occurred_at: Time.utc(2026, 12, 1, 10), received_at: Time.current
      )

      post webhooks_activity_updates_path, headers: headers(payload, event: "pull_request_review_comment"),
        as: :json, params: payload
    end
  end
end
