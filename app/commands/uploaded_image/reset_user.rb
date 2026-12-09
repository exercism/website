# Deals with a user's uploaded images when their account is reset or deleted
# (User::ResetAccount), once their other data is cleared. Images that something
# still shows, such as a post now owned by the ghost user, move to the ghost
# user. They keep loading there, and so does any other post or message that
# embeds them. The rest are destroyed, which makes Active Storage purge their
# stored files in a job.
class UploadedImage::ResetUser
  include Mandate

  initialize_with :user

  def call
    move_images_in_use_to_ghost!
    destroy_other_images!
  end

  private
  def move_images_in_use_to_ghost!
    images.where(id: UploadedImage::Reference.select(:uploaded_image_id)).update_all(user_id: User::GHOST_USER_ID)
  end

  def destroy_other_images! = images.find_each(&:destroy!)

  def images = UploadedImage.where(user_id: user.id)
end
