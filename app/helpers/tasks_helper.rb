module TasksHelper
  VISIBILITIES = { 0 => [ "Public", "globe" ], 1 => [ "Unlisted", "link" ], 2 => [ "Private", "lock" ] }.freeze

  def task_overdue?(task)
    task.due_date.present? && task.due_date < Date.current
  end

  def task_due_text(task)
    days = (task.due_date - Date.current).to_i

    case days
    when 0 then "Due today"
    when 1 then "Due tomorrow"
    when 2.. then "Due in #{days} days"
    else "#{pluralize(-days, "day")} overdue"
    end
  end
end
