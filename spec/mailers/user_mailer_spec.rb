require "rails_helper"

RSpec.describe UserMailer, type: :mailer do
  let(:user) { create_user("reader", pin: 4821) }

  it "sends the PIN" do
    mail = described_class.with(user: user).send_pin

    expect(mail).to have_attributes(
      subject: "Verification PIN Code", to: [ user.email ], from: [ "noreply@contact.tasktrackflow.com" ]
    )
    expect(mail.body.encoded).to include("4821")
  end

  it "greets a new user by name, or by email without one" do
    expect(described_class.with(user: user).welcome_email.body.encoded).to include("Hi reader,")

    user.username = ""
    expect(described_class.with(user: user).welcome_email.body.encoded).to include("Hi reader@example.com,")
  end

  it "tells a new user what they can do, with no empty points" do
    points = Nokogiri::HTML(described_class.with(user: user).welcome_email.body.decoded).css("li").map { |point| point.text.strip }

    expect(points).to match([ /\ACreate tasks/, /\AShare them/, /\AComment on tasks/ ])
  end

  it "escapes HTML in a username" do
    user.username = "<b>x</b>"

    expect(described_class.with(user: user).welcome_email.body.encoded).not_to include("<b>x</b>")
  end
end
