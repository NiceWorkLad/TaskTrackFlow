require "rails_helper"

RSpec.describe User, type: :model do
  describe "validation" do
    it "needs an email and a password" do
      expect(User.new.tap(&:valid?).errors.attribute_names).to contain_exactly(:email, :password)
    end

    it "needs at least 6 characters of password" do
      expect(User.new(email: "a@example.com", password: "12345")).not_to be_valid
      expect(User.new(email: "a@example.com", password: "123456")).to be_valid
    end

    it "refuses an email that is taken, whatever its case or spacing" do
      create_user("taken")

      expect(User.new(email: " TAKEN@example.com ", password: "password123")).not_to be_valid
    end
  end

  it "starts unverified and is sent a welcome email" do
    expect { create_user }.to have_enqueued_mail(UserMailer, :welcome_email).once
    expect(User.last.email_verified).to be(false)
  end

  it "queues a PIN email when asked for one" do
    user = create_user

    expect { user.deliver_pin! }.to have_enqueued_job(SendPinJob).with(user.id)
  end

  it "takes its tasks and every comment thread it started with it when deleted" do
    user, other = create_user, create_user("other")
    user.tasks.create!(title: "Mine", body: "x").comments.create!(user: other, body: "On mine")
    their_task = other.tasks.create!(title: "Theirs", body: "x")
    thread = their_task.comments.create!(user: user, body: "My thread")
    their_task.comments.create!(user: other, body: "Their reply", parent: thread)
    their_task.comments.create!(user: user, body: "My reply", parent: thread)
    kept = their_task.comments.create!(user: other, body: "Their own")

    user.destroy!

    expect(Task.all).to eq([ their_task ])
    expect(Comment.all).to eq([ kept ])
  end

  describe ".from_omniauth" do
    def google(email: "google@example.com", name: "Goo Gle")
      OmniAuth::AuthHash.new(provider: "google_oauth2", uid: "123", info: { email: email, name: name })
    end

    it "creates a verified user" do
      expect(User.from_omniauth(google)).to have_attributes(
        persisted?: true, email: "google@example.com", username: "Goo Gle", uid: "123", email_verified: true
      )
    end

    it "names the user after their email when Google gives no name" do
      expect(User.from_omniauth(google(name: nil)).username).to eq("google")
    end

    it "links an existing user and keeps their username" do
      user = create_user("google")

      expect { expect(User.from_omniauth(google)).to eq(user) }.not_to change(User, :count)
      expect(user.reload).to have_attributes(username: "google", provider: "google_oauth2", uid: "123")
    end

    it "finds an existing user whatever the case of the email" do
      user = create_user("google")

      expect(User.from_omniauth(google(email: "Google@Example.com"))).to eq(user)
    end

    it "doesn't save a user without an email" do
      expect(User.from_omniauth(google(email: nil))).not_to be_persisted
    end
  end
end
