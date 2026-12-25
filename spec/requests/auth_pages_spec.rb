require "rails_helper"

RSpec.describe "Log in and sign up", type: :request do
  before { Rails.application.reload_routes_unless_loaded }

  let(:details) { { username: "newbie", email: "new@example.com", password: "password123", password_confirmation: "password123" } }

  it "links each page to the other" do
    get new_user_session_path
    expect(response.body).to include("Sign in with Google", %(href="#{new_user_registration_path}"))

    get new_user_registration_path
    expect(response.body).to include("Sign up with Google", %(href="#{new_user_session_path}"), terms_path, privacy_path)
  end

  it "creates an account and logs in" do
    expect { post user_registration_path, params: { user: details } }.to change(User, :count).by(1)
    expect(User.last.username).to eq("newbie")

    get profile_path
    expect(response.body).to include("My Profile")
  end

  it "explains why an account wasn't created" do
    post user_registration_path, params: { user: details.merge(password_confirmation: "different") }

    expect(response).to have_http_status(422)
    expect(response.body).to include("Password confirmation doesn&#39;t match Password", "newbie")
  end

  it "refuses a wrong password" do
    User.create!(details)
    post user_session_path, params: { user: { email: details[:email], password: "wrong-password" } }

    expect(response).to have_http_status(422)
    expect(Nokogiri::HTML(response.body).at_css(".alert").text).to match(/invalid email or password/i)
  end
end
