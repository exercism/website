class Forum::Upload::Create
  include Mandate

  initialize_with :user, :file

  def call = Forum::Upload.create!(user:, file:)
end
