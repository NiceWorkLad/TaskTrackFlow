require "rails_helper"

RSpec.describe TasksHelper, type: :helper do
  {
    -2 => "2 days overdue", -1 => "1 day overdue", 0 => "Due today", 1 => "Due tomorrow", 2 => "Due in 2 days"
  }.each do |days, text|
    it "says \"#{text}\" for a task due in #{days} days" do
      task = Task.new(due_date: Date.current + days)

      expect(helper.task_due_text(task)).to eq(text)
      expect(helper.task_overdue?(task)).to be(days.negative?)
    end
  end

  it "never calls a task without a due date overdue" do
    expect(helper.task_overdue?(Task.new)).to be(false)
  end
end
