require "rails_helper"

RSpec.describe "Dev page", type: :request do
  it "ignores messages passed in the address" do
    get "/dev", params: { flash_type: "alert", flash_message: "Your account is locked" }

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Your account is locked")
  end

  it "leaves private columns out of the data drawing" do
    get "/dev"

    names = Nokogiri::HTML(response.body).css(".page-dev__tables th").map(&:text)
    expect(names).to include("username", "due_date", "parent_id")
    expect(names.grep(/password|pin|token|uid/)).to be_empty
  end

  it "lists the app's routes" do
    get "/dev"

    expect(response.body).to include("pages#home", "pages#profile", "tasks#index", "/tasks/:task_id/comments")
  end

  it "renders Markdown without anything unsafe" do
    post "/dev/markdown", params: { text: "**hi** <script>alert(1)</script><img src=x onerror=alert(1)>" }

    preview = Nokogiri::HTML(response.body).at_css(".markdown-preview")
    expect(preview.at_css("strong").text).to eq("hi")
    expect(preview.css("script, [onerror]")).to be_empty
  end
end
