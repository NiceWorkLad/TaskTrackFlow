require "rails_helper"

RSpec.describe "Accounts", type: :request do
  before { Rails.application.reload_routes_unless_loaded }

  let(:user) { create_user }

  it "logs in, whatever the case of the email, and out" do
    post user_session_path, params: { user: { email: user.email.upcase, password: "password123" } }
    get profile_path
    expect(response.body).to include("My Profile", user.email)

    delete destroy_user_session_path
    get profile_path
    expect(response.body).to include("You must be signed in")
  end

  it "doesn't let a sign-up verify itself" do
    post user_registration_path, params: { user: {
      username: "sneaky", email: "sneaky@example.com", password: "password123", password_confirmation: "password123",
      verified: true, email_verified: true
    } }

    expect(User.find_by!(username: "sneaky").email_verified).to be(false)
  end

  it "deletes the account and its tasks" do
    user.tasks.create!(title: "Task", body: "Body")
    sign_in user

    expect { delete user_registration_path }.to change(User, :count).by(-1).and change(Task, :count).by(-1)
  end

  it "asks for a verified email before showing the new task form" do
    sign_in user
    get new_task_path
    expect(response.body).to include("Please verify your email")

    user.update!(email_verified: true)
    get new_task_path
    expect(response.body).to include("task[title]")
  end

  describe "resetting a password" do
    it "emails a link that sets a new password" do
      post user_password_path, params: { user: { email: user.email } }
      email = ActionMailer::Base.deliveries.last
      expect(email.to).to eq([ user.email ])
      expect(email.from).to eq([ "noreply@contact.tasktrackflow.com" ])

      token = email.body.encoded[/reset_password_token=([\w-]+)/, 1]
      get edit_user_password_path(reset_password_token: token)
      expect(response).to have_http_status(:ok)

      put user_password_path, params: { user: {
        reset_password_token: token, password: "changed-it", password_confirmation: "changed-it"
      } }
      expect(user.reload.valid_password?("changed-it")).to be(true)
    end

    it "refuses a made-up link" do
      put user_password_path, params: { user: {
        reset_password_token: "nope", password: "changed-it", password_confirmation: "changed-it"
      } }

      expect(response).to have_http_status(422)
    end
  end

  describe "signing in with Google" do
    around do |example|
      OmniAuth.config.test_mode = true
      example.run
    ensure
      OmniAuth.config.mock_auth.delete(:google_oauth2)
      OmniAuth.config.test_mode = false
    end

    def return_from_google(email:)
      OmniAuth.config.mock_auth[:google_oauth2] =
        OmniAuth::AuthHash.new(provider: "google_oauth2", uid: "123", info: { email: email, name: "Goo" })
      get user_google_oauth2_omniauth_callback_path
    end

    it "signs a new user in" do
      expect { return_from_google(email: "goo@example.com") }.to change(User, :count).by(1)

      get profile_path
      expect(response.body).to include("goo@example.com", "Your email is verified.")
    end

    it "locks out whoever signed up with the email before its owner did" do
      squatter = open_session
      squatter.post user_registration_path, params: { user: {
        username: "squatter", email: "goo@example.com", password: "password123", password_confirmation: "password123"
      } }
      squatter.get profile_path
      expect(squatter.response.body).to include("My Profile")

      return_from_google(email: "goo@example.com")
      get profile_path
      expect(response.body).to include("My Profile")

      squatter.get profile_path
      expect(squatter.response.body).to include("You must be signed in")
      squatter.post user_session_path, params: { user: { email: "goo@example.com", password: "password123" } }
      expect(squatter.response).to have_http_status(422)
    end

    it "explains when it doesn't work" do
      expect { return_from_google(email: nil) }.not_to change(User, :count)

      expect(response).to redirect_to(new_user_registration_url)
      expect(flash[:alert]).to eq("There was a problem signing you in with Google.")
    end
  end
end
