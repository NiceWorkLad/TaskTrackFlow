module PagesHelper
  # Columns shown on the public dev page. Anything not named here stays private.
  DEV_TABLES = {
    User => %w[id username email email_verified created_at],
    Task => %w[id user_id title description body due_date completed visibility created_at updated_at],
    Comment => %w[id user_id task_id parent_id body created_at]
  }.freeze

  DEV_CONTROLLERS = %w[pages tasks comments settings verify].freeze

  def dev_icons
    Rails.root.glob("app/views/shared/icons/_*.html.erb").map { |file| file.basename.to_s[/\A_(\w+)/, 1] }.sort
  end

  def dev_columns(model)
    model.columns.select { |column| DEV_TABLES.fetch(model).include?(column.name) }
  end

  # [verb, path, controller#action] for the app's own routes.
  def dev_routes
    Rails.application.routes.routes.filter_map do |route|
      controller, action = route.defaults.values_at(:controller, :action)
      next unless DEV_CONTROLLERS.include?(controller)

      [ route.verb, route.path.spec.to_s.delete_suffix("(.:format)"), "#{controller}##{action}" ]
    end.uniq
  end
end
