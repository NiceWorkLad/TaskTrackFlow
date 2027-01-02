require "rails_helper"

# What only a real browser can check: the JavaScript controllers.
RSpec.describe "In the browser", type: :system do
  let(:user) { create_user("writer", email_verified: true) }
  let(:task) { user.tasks.create!(title: "Plan", body: "Body") }

  before { sign_in user }

  it "creates a task, then deletes it" do
    visit new_task_path
    fill_in "Title", with: "Buy milk"
    fill_in "Body", with: "Two **pints**"
    find("label", text: "Private").click
    click_on "Create task"

    expect(page).to have_text("Task was successfully created.")
    expect(Task.last).to have_attributes(title: "Buy milk", visibility: 2)

    visit edit_task_path(Task.last)
    accept_confirm { click_on "Delete" }
    expect(page).to have_text("Task was successfully deleted.")
  end

  it "posts a comment with Enter, replies to it and deletes the thread" do
    visit task_path(task)
    find("#new-comment-body").send_keys("First line", %i[shift enter], "second line", :enter)

    expect(page).to have_css("#comments .comment__body", text: /First line\s+second line/, count: 1)
    expect(find("#new-comment-body").value).to eq("")

    click_on "Reply"
    find("textarea[id^=reply-body]").send_keys("My reply", :enter)
    expect(page).to have_css(".comment-replies .comment__body", text: "My reply", count: 1)
    expect(page).to have_button("1 reply")

    click_on "1 reply"
    expect(page).to have_no_text("My reply")

    accept_confirm { click_on "Delete" }
    expect(page).to have_no_css("#comments .comment")
    expect(Comment.count).to eq(0)
  end

  it "hides comment controls from people who can't use them" do
    task.comments.create!(user: user, body: "Mine")

    sign_in create_user("other")
    visit task_path(task)
    expect(page).to have_button("Reply")
    expect(page).to have_no_button("Delete")

    sign_out :user
    visit task_path(task)
    expect(page).to have_text("Mine")
    expect(page).to have_no_button("Reply")
  end

  it "moves through the PIN boxes and submits after the last one" do
    user.update!(email_verified: false, pin: 1234, pin_sent_at: Time.current)
    visit verify_path
    "1234".each_char.with_index do |digit, index|
      expect(page).to have_css("#user_pin_#{index}:focus")
      find("#user_pin_#{index}").send_keys(digit)
    end

    expect(page).to have_text("Your email address has been verified!")
  end

  it "remembers the chosen theme" do
    visit profile_path
    find("label", text: "Dark").click
    expect(page).to have_css("html[data-theme=dark]")

    visit root_path
    expect(page).to have_css("html[data-theme=dark]")
  end
end
