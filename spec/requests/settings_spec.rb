require "rails_helper"

RSpec.describe "Username settings", type: :request do
  let(:user) { create_user("before") }

  it "changes the username and nothing else" do
    sign_in user
    patch settings_username_path, params: { user: { username: "after", email: "new@example.com", email_verified: true } }

    expect(response).to redirect_to(profile_path)
    expect(user.reload).to have_attributes(username: "after", email: "before@example.com", email_verified: false)
  end

  it "answers a request without a username as a bad request" do
    sign_in user
    patch settings_username_path

    expect(response).to have_http_status(:bad_request)
  end

  it "sends signed-out visitors to log in" do
    patch settings_username_path, params: { user: { username: "after" } }

    expect(response).to redirect_to(new_user_session_path)
  end
end
