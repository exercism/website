namespace :uploaded_images do
  desc "Record which uploaded images every record shows, for records saved before references existed. " \
       "Images that nothing shows are deleted a day later."
  task update_references: :environment do
    Rails.application.eager_load!
    ApplicationRecord.descendants.select { |model| model.include?(UsesUploadedImages) }.each do |model|
      model.find_each(&:update_uploaded_image_references)
      puts "Recorded the uploaded images of #{model.count} #{model.model_name.human.pluralize.downcase}."
    end
  end
end
