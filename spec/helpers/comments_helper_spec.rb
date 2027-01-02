require "rails_helper"

RSpec.describe CommentsHelper, type: :helper do
  it "says how long ago a comment was written, with the exact time for machines" do
    freeze_time do
      time = Nokogiri::HTML.fragment(helper.comment_time(Comment.new(created_at: 5.minutes.ago))).at_css("time")

      expect(time.text).to eq("5 minutes ago")
      expect(Time.iso8601(time["datetime"])).to eq(5.minutes.ago)
    end
  end
end
