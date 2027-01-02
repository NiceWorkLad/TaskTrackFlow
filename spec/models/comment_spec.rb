require "rails_helper"

RSpec.describe Comment, type: :model do
  include ActiveSupport::Testing::Assertions
  include Turbo::Broadcastable::TestHelper

  let(:user) { create_user }
  let(:task) { user.tasks.create!(title: "Task", body: "Body") }
  let(:comment) { task.comments.create!(user: user, body: "Comment") }

  def reply_to(parent, on: task)
    on.comments.build(user: user, body: "Reply", parent_id: parent.is_a?(Comment) ? parent.id : parent)
  end

  describe "validation" do
    it "needs a body, a user and a task" do
      expect(Comment.new(body: " ").tap(&:valid?).errors.attribute_names).to contain_exactly(:body, :user, :task)
    end

    it "allows a reply to a top-level comment" do
      expect(reply_to(comment)).to be_valid
    end

    it "refuses a reply to a reply" do
      expect(reply_to(reply_to(comment).tap(&:save!))).not_to be_valid
    end

    it "refuses a reply to a comment on another task" do
      other_task = user.tasks.create!(title: "Other", body: "Body")

      expect(reply_to(comment, on: other_task)).not_to be_valid
    end

    it "refuses a reply to a comment that doesn't exist" do
      expect(reply_to(0)).not_to be_valid
    end
  end

  it "takes its replies with it when deleted" do
    reply_to(comment).save!

    expect { comment.destroy! }.to change(Comment, :count).from(2).to(0)
  end

  describe "live updates" do
    def updates(&block)
      capture_turbo_stream_broadcasts([ task, :comments ], &block).map { |stream| [ stream["action"], stream["target"] ] }
    end

    it "adds a new comment to the top of the list" do
      task
      expect(updates { comment }).to eq([ %w[prepend comments] ])
    end

    it "adds a reply to its thread and refreshes the reply count" do
      comment
      expect(updates { reply_to(comment).save! }).to eq([
        [ "prepend", "replies-section-#{comment.id}" ],
        [ "update", "replies-button-container-#{comment.id}" ]
      ])
    end

    it "removes a deleted reply and refreshes the reply count" do
      reply = reply_to(comment).tap(&:save!)

      expect(updates { reply.destroy! }).to eq([
        [ "remove", "comment_#{reply.id}" ],
        [ "update", "replies-button-container-#{comment.id}" ]
      ])
    end

    it "escapes HTML in what it sends" do
      task
      streams = capture_turbo_stream_broadcasts([ task, :comments ]) do
        task.comments.create!(user: user, body: "<img src=x onerror=alert(1)>")
      end

      expect(streams.first.to_html).to include("&lt;img src=x")
      expect(streams.first.css("img")).to be_empty
    end
  end
end
