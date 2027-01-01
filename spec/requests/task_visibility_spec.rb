require "rails_helper"

RSpec.describe "Who can see a task", type: :request do
  let(:owner) { create_user("owner", email_verified: true) }
  let(:visitor) { create_user("visitor", email_verified: true) }

  before do
    %w[Public Unlisted Private].each_with_index do |name, visibility|
      owner.tasks.create!(title: "#{name} plan", body: "#{name} body", visibility: visibility)
    end
  end

  def titles
    Nokogiri::HTML(response.body).css(".task-card__title").map { |title| title.text.strip }
  end

  it "lists only public tasks publicly, even to their owner or in a search" do
    get public_tasks_path
    expect(titles).to eq([ "Public plan" ])

    sign_in owner
    get public_tasks_path(query: "plan")
    expect(titles).to eq([ "Public plan" ])
  end

  it "lists all of your own tasks and nobody else's" do
    sign_in owner
    get tasks_path
    expect(titles).to contain_exactly("Public plan", "Unlisted plan", "Private plan")

    sign_in visitor
    get tasks_path(query: "plan")
    expect(titles).to be_empty
  end

  it "opens an unlisted task for anyone with the link" do
    get task_path(Task.find_by!(visibility: 1))
    expect(response.body).to include("Unlisted body")
  end

  it "hides everything about a private task from others" do
    task = Task.find_by!(visibility: 2)
    task.comments.create!(user: owner, body: "Secret comment")

    [ nil, visitor ].each do |viewer|
      sign_in viewer if viewer
      get task_path(task)

      expect(response.body).to include("You do not have permission")
      expect(response.body).not_to match(/Private plan|Private body|Secret comment|turbo-cable-stream-source/)
    end
  end

  it "answers an unknown task with not found" do
    get task_path("nope")
    expect(response).to have_http_status(:not_found)
  end

  it "ignores an owner sent with a new task" do
    sign_in visitor
    post tasks_path, params: { task: { title: "Planted", body: "x", user_id: owner.id } }

    expect(Task.find_by!(title: "Planted").user).to eq(visitor)
  end

  [ "", "7" ].each do |visibility|
    it "refuses visibility #{visibility.inspect}" do
      sign_in owner

      expect { post tasks_path, params: { task: { title: "T", body: "x", visibility: visibility } } }.not_to change(Task, :count)
      expect(response).to have_http_status(422)
    end
  end

  [ :title, :body ].each do |field|
    it "doesn't let an edit blank out the #{field}" do
      sign_in owner
      task = owner.tasks.first

      expect { patch task_path(task), params: { task: { field => " " } } }.not_to change { task.reload[field] }
      expect(response).to have_http_status(422)
      expect(response.body).to include("#{field.to_s.capitalize} can&#39;t be blank")
    end
  end

  it "remembers the chosen view and ignores an unknown one" do
    get public_tasks_path(view: "list")
    get public_tasks_path(view: "nonsense")

    expect(Nokogiri::HTML(response.body).css(".task-row").size).to eq(1)
  end
end
