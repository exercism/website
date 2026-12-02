require "test_helper"

class Forum::Threads::SolutionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @author = create :user
    @thread = create :forum_thread, user: @author
    create :forum_post, thread: @thread
    @reply = create :forum_post, thread: @thread
  end

  test "the author can mark and unmark a solution" do
    sign_in!(@author)

    patch forum_thread_solution_path(@thread), params: { post_id: @reply.id }
    assert_redirected_to forum_thread_path(@thread.slug, @thread)
    assert_equal @reply, @thread.reload.solution_post

    delete forum_thread_solution_path(@thread)
    assert_redirected_to forum_thread_path(@thread.slug, @thread)
    refute @thread.reload.solved?
  end

  test "staff can mark a solution" do
    sign_in! create(:user, roles: [:maintainer_admin])

    patch forum_thread_solution_path(@thread), params: { post_id: @reply.id }

    assert @thread.reload.solved?
  end

  test "other users can't" do
    sign_in!

    patch forum_thread_solution_path(@thread), params: { post_id: @reply.id }

    assert_equal I18n.t("forum.errors.solution_not_markable"), inertia_errors[:base]
    refute @thread.reload.solved?
  end

  test "the opening post can't be the solution" do
    sign_in!(@author)

    patch forum_thread_solution_path(@thread), params: { post_id: @thread.first_post.id }

    refute @thread.reload.solved?
  end

  test "signed-out visitors go to sign in" do
    patch forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: { "X-Inertia" => "true" }

    assert_response :conflict
    refute @thread.reload.solved?
  end

  private
  def inertia_errors = session[:inertia_errors].with_indifferent_access

  test "a deleted post can't be marked as the solution" do
    sign_in!(@author)
    @reply.update!(deleted_at: Time.current)

    patch forum_thread_solution_path(@thread), params: { post_id: @reply.id }

    refute @thread.reload.solved?
  end
end
