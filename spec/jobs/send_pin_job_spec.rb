require "rails_helper"

RSpec.describe SendPinJob, type: :job do
  it "saves a new 4-digit PIN and emails it" do
    user = create_user(email_verified: true)

    freeze_time do
      expect { described_class.perform_now(user.id) }.to change(ActionMailer::Base.deliveries, :count).by(1)
      expect(user.reload).to have_attributes(pin: be_between(1000, 9999), pin_sent_at: Time.current, email_verified: false)
    end

    email = ActionMailer::Base.deliveries.last
    expect(email.to).to eq([ user.email ])
    expect(email.body.encoded).to include(user.pin.to_s)
  end
end
