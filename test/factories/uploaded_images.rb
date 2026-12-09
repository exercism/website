FactoryBot.define do
  factory :uploaded_image, class: "UploadedImage" do
    user { create :user }
    file do
      Rack::Test::UploadedFile.new(Rails.root.join("app", "images", "favicon.png"), "image/png", original_filename: "screenshot.png")
    end
  end
end
