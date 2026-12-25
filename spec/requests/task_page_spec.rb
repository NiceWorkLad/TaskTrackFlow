require "rails_helper"

RSpec.describe "Task page", type: :request do
  def create_user(name)
    User.create!(email: "#{name}@example.com", password: "password123", username: name)
  end

  let(:owner) { create_user("owner") }
  let(:visitor) { create_user("visitor") }
  let(:task) { owner.tasks.create!(title: "Shared plan", body: "Some **bold** text", visibility: 1) }

  it "offers editing to the owner only" do
    sign_in owner
    get task_path(task)
    expect(response.body).to include(edit_task_path(task), "Unlisted")

    sign_in visitor
    get task_path(task)
    expect(response.body).not_to include(edit_task_path(task))
  end

  it "asks a signed-out visitor to log in to comment" do
    get task_path(task)

    expect(response.body).to include("to leave a comment")
    expect(response.body).not_to include("new-comment-body")
  end

  it "does not reveal a private task's title" do
    task.update!(visibility: 2)
    sign_in visitor
    get task_path(task)

    expect(response.body).not_to include("Shared plan")
  end

  it "keeps a comment and its replies in one element, so they are removed together" do
    comment = task.comments.create!(user: visitor, body: "First")
    reply = task.comments.create!(user: owner, body: "Second", parent_id: comment.id)
    get task_path(task)

    thread = Nokogiri::HTML(response.body).at_css("#comment_#{comment.id}")
    expect(thread.at_css("#comment_#{reply.id}")).to be_present
    expect(thread.at_css("#replies-button-#{comment.id}").text.strip).to eq("1 reply")
  end

  it "adds a posted comment to the page" do
    sign_in visitor
    post task_comments_path(task), params: { comment: { body: "Hello" } }, as: :turbo_stream

    expect(response.body).to include('action="prepend" target="comments"', "Hello")
  end
end
