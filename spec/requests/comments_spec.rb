require "rails_helper"

RSpec.describe "Comments", type: :request do
  let(:owner) { create_user("owner") }
  let(:visitor) { create_user("visitor") }
  let(:task) { owner.tasks.create!(title: "Task", body: "Body") }
  let!(:comment) { task.comments.create!(user: visitor, body: "First") }

  def add_comment(**attributes)
    post task_comments_path(task), params: { comment: { body: "New", **attributes } }
  end

  it "sends signed-out visitors to log in" do
    expect { add_comment }.not_to change(Comment, :count)
    expect(response).to redirect_to(new_user_session_path)

    expect { delete task_comment_path(task, comment) }.not_to change(Comment, :count)
    expect(response).to redirect_to(new_user_session_path)
  end

  describe "as a visitor" do
    before { sign_in visitor }

    it "always signs a comment with the person who wrote it" do
      add_comment(user_id: owner.id)

      expect(Comment.last).to have_attributes(user: visitor, body: "New")
    end

    it "explains when a comment is blank" do
      expect { add_comment(body: " ") }.not_to change(Comment, :count)

      follow_redirect!
      expect(response.body).to include("Comment could not be added at this time.")
    end

    it "updates the thread's reply count when replying and deleting" do
      post task_comments_path(task), params: { comment: { body: "Reply", parent_id: comment.id } }, as: :turbo_stream
      expect(response.body).to include("replies-section-#{comment.id}", "1 reply")

      delete task_comment_path(task, Comment.last), as: :turbo_stream
      expect(response.body).to include(%(action="remove")).and include("replies-button-container-#{comment.id}")
      expect(response.body).not_to include("1 reply")
    end

    it "can comment on an unlisted task but not a private one" do
      task.update!(visibility: 1)
      expect { add_comment }.to change(Comment, :count).by(1)

      task.update!(visibility: 2)
      expect { add_comment }.not_to change(Comment, :count)
      expect(response).to redirect_to(tasks_path)
    end

    it "can't delete a comment through a different task" do
      other_task = visitor.tasks.create!(title: "Other", body: "Body")

      expect { delete task_comment_path(other_task, comment) }.not_to change(Comment, :count)
      expect(response).to have_http_status(:not_found)
    end
  end

  it "doesn't let a task's owner delete someone else's comment" do
    sign_in owner

    expect { delete task_comment_path(task, comment) }.not_to change(Comment, :count)
    expect(flash[:alert]).to eq("You cannot delete this comment.")
  end
end
