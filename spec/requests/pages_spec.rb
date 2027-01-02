require "rails_helper"

RSpec.describe "Pages", type: :request do
  before { Rails.application.reload_routes_unless_loaded }

  %w[/ /docs /dev /privacy /terms /profile /public_tasks /users/sign_in /users/sign_up /users/password/new /up].each do |path|
    it "shows #{path} to a signed-out visitor" do
      get path
      expect(response).to have_http_status(:ok)
    end
  end

  %w[/ /docs /dev /profile /tasks /tasks/new /public_tasks /verify /users/edit].each do |path|
    it "shows #{path} to a signed-in user" do
      sign_in create_user
      get path
      expect(response).to have_http_status(:ok)
    end
  end

  %w[/tasks /tasks/new].each do |path|
    it "sends a signed-out visitor from #{path} to log in" do
      get path
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  it "cuts off very long Markdown on the dev page" do
    post dev_markdown_path, params: { text: "a" * (PagesController::MARKDOWN_DEMO_LIMIT + 1) }

    text = Nokogiri::HTML(response.body).at_css(".markdown-preview").text.strip
    expect(text.length).to eq(PagesController::MARKDOWN_DEMO_LIMIT)
  end
end
