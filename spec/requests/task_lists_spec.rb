require "rails_helper"

RSpec.describe "Task lists", type: :request do
  let(:user) do
    User.new(username: "lister", email: "lister@example.com", password: "Passw0rd!list").tap do |u|
      u.save!(validate: false)
    end
  end

  def add_task(title, **attributes)
    Task.create!(title: title, body: "Text", user: user, **attributes)
  end

  %w[grid list].each do |view|
    describe "in #{view} view" do
      before { sign_in user }

      it "says how a due date relates to today" do
        add_task("Late", due_date: Date.current - 3)
        add_task("Now", due_date: Date.current)
        add_task("Next", due_date: Date.current + 1)
        add_task("Later", due_date: Date.current + 5)

        get tasks_path(view: view)

        expect(response.body).to include("3 days overdue", "Due today", "Due tomorrow", "Due in 5 days")
      end

      it "shows a completed task as done, never overdue" do
        add_task("Finished", completed: true, due_date: Date.current - 3)

        get tasks_path(view: view)

        expect(response.body).to include("Done")
        expect(response.body).not_to include("overdue")
      end

      it "names the author on the public list only" do
        add_task("Shared", visibility: 0)

        get tasks_path(view: view)
        expect(response.body).not_to include("by lister")

        get public_tasks_path(view: view)
        expect(response.body).to include("by lister")
      end

      it "marks the current view" do
        get tasks_path(view: view)

        current = Nokogiri::HTML(response.body).css(".view-toggle [aria-current]")
        expect(current.map { |link| link.text.strip }).to eq([ view.capitalize ])
      end
    end
  end

  it "keeps the search when switching view" do
    sign_in user
    get tasks_path(query: "milk")

    links = Nokogiri::HTML(response.body).css(".view-toggle a").map { |link| link["href"] }
    expect(links).to all(include("query=milk"))
  end

  it "explains an empty list and an empty search" do
    sign_in user

    get tasks_path
    expect(response.body).to include("No tasks yet")

    get tasks_path(query: "nothing")
    expect(response.body).to include("No tasks match your search")

    get public_tasks_path
    expect(response.body).to include("No public tasks yet")
  end
end
