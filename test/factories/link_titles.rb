FactoryBot.define do
  factory :link_title do
    url { "https://example.com/#{SecureRandom.hex(4)}" }
    title { "A page" }
    fetched_at { Time.current }
  end
end
