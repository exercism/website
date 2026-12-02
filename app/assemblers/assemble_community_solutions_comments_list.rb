class AssembleCommunitySolutionsCommentsList
  include Mandate

  initialize_with :solution, :user

  def call
    { items: SerializeSolutionComments.(solution.comments.visible_to(user), user) }
  end
end
