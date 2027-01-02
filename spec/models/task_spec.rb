require "rails_helper"

RSpec.describe Task, type: :model do
  let(:user) { create_user }

  def add_task(**attributes)
    user.tasks.create!(title: "Title", body: "Body", **attributes)
  end

  it "gets a different UUID each time" do
    ids = [ add_task.id, add_task.id ]

    expect(ids).to all(match(/\A\h{8}-\h{4}-4\h{3}-[89ab]\h{3}-\h{12}\z/))
    expect(ids.uniq.size).to eq(2)
  end

  it "starts public and unfinished" do
    expect(add_task).to have_attributes(visibility: 0, completed: false)
  end

  it "only accepts a known visibility" do
    task = add_task

    [ 0, 1, 2 ].each { |value| expect(task.tap { |t| t.visibility = value }).to be_valid }
    [ -1, 3, nil ].each { |value| expect(task.tap { |t| t.visibility = value }).not_to be_valid }
  end

  describe ".search" do
    it "looks in the title, description and body, ignoring case" do
      matches = [ add_task(title: "Buy MILK"), add_task(description: "milk run"), add_task(body: "get milk") ]
      add_task(title: "Bread")

      expect(Task.search("Milk")).to match_array(matches)
    end

    it "returns everything for a blank search" do
      task = add_task

      expect(Task.search("")).to eq([ task ])
      expect(Task.search(nil)).to eq([ task ])
    end

    it "treats SQL in a search as plain text" do
      add_task

      expect(Task.search("' OR 1=1 --")).to be_empty
    end

    it "stays inside the scope it is called on" do
      add_task(title: "milk")
      theirs = create_user("other").tasks.create!(title: "milk", body: "x")

      expect(theirs.user.tasks.search("milk")).to eq([ theirs ])
    end
  end

  it "takes its comments and their replies with it when deleted" do
    task = add_task
    comment = task.comments.create!(user: user, body: "Comment")
    task.comments.create!(user: user, body: "Reply", parent: comment)

    expect { task.destroy! }.to change(Comment, :count).from(2).to(0)
  end
end
