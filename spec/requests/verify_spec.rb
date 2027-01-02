require "rails_helper"

RSpec.describe "Email verification", type: :request do
  let(:user) { create_user(pin: 1234, pin_sent_at: 1.minute.ago) }

  def enter(pin)
    digits = 4.times.to_h { |index| [ "pin_#{index}", pin[index].to_s ] }
    put verify_path, params: { user: digits }
  end

  describe "signed in" do
    before { sign_in user }

    it "shows the PIN form" do
      get verify_path

      expect(response).to have_http_status(:ok)
      expect(Nokogiri::HTML(response.body).css("input.code-input").size).to eq(4)
    end

    it "sends a PIN" do
      expect { post verify_path }.to have_enqueued_job(SendPinJob).with(user.id)
      expect(response).to redirect_to(verify_path)
    end

    it "accepts the right PIN" do
      enter "1234"

      expect(response).to redirect_to(root_url)
      expect(user.reload.email_verified).to be(true)
    end

    [ "9999", "123", "" ].each do |pin|
      it "refuses #{pin.inspect}" do
        enter pin

        expect(response.body).to include("The code you entered is invalid.")
        expect(user.reload.email_verified).to be(false)
      end
    end

    it "accepts a PIN for 15 minutes" do
      user.update!(pin_sent_at: 14.minutes.ago)
      enter "1234"

      expect(user.reload.email_verified).to be(true)
    end

    { "an expired PIN" => 16.minutes, "a PIN that was never sent" => nil }.each do |name, age|
      it "refuses #{name} and offers another" do
        user.update!(pin_sent_at: age&.ago)
        enter "1234"

        expect(response.body).to include("Your PIN has expired", "Resend code")
        expect(user.reload.email_verified).to be(false)
      end
    end

    it "stops checking PINs after 10 tries in a day, even the right one or a new one" do
      counter = ActiveSupport::Cache::MemoryStore.new
      allow(Rails.cache).to receive(:increment) { |*args, **options| counter.increment(*args, **options) }

      10.times { enter "9999" }
      expect(response.body).to include("The code you entered is invalid.")

      user.update!(pin: 4321, pin_sent_at: Time.current)
      enter "4321"
      expect(response).to redirect_to(verify_path)
      expect(flash[:alert]).to include("Too many tries")
      expect(user.reload.email_verified).to be(false)

      travel 25.hours do
        user.update!(pin_sent_at: Time.current)
        sign_in user
        enter "4321"
        expect(user.reload.email_verified).to be(true)
      end
    end

    it "answers a request without a PIN as a bad request" do
      put verify_path

      expect(response).to have_http_status(:bad_request)
    end
  end

  it "sends signed-out visitors to log in" do
    get verify_path
    expect(response).to redirect_to(new_user_session_path)

    post verify_path
    expect(response).to redirect_to(new_user_session_path)

    enter "1234"
    expect(response).to redirect_to(new_user_session_path)
  end
end
