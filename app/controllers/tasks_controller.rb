class TasksController < ApplicationController
  before_action :authenticate_user!, except: [ :public_index, :show ]
  before_action :require_verified_email, only: :create
  before_action :set_view_mode, only: [ :index, :public_index ]
  before_action :set_own_task, only: [ :edit, :update, :destroy ]

  def index
    @tasks = current_user.tasks
    @tasks = @tasks.search(params[:query]) if params[:query].present?
    @tasks = @tasks.order(due_date: :asc)
    @user = current_user
  end

  def public_index
    @tasks = Task.where(visibility: 0)
    @tasks = @tasks.search(params[:query]) if params[:query].present?
    @tasks = @tasks.order(due_date: :asc)
  end

  def show
    @task = Task.find(params[:id])
    @showuser = @task.visibility < 2 || current_user&.id == @task.user_id
    @comments = Comment.where(task_id: @task.id, parent_id: nil)
    @recentComments = @comments.order(created_at: :desc)
    @current_user = current_user
  end

  def new
    @task = Task.new
    @user = current_user
  end

  def create
    @task = current_user.tasks.new(task_params)
    if save_complete_task
      redirect_to tasks_path, notice: "Task was successfully created."
    else
      @user = current_user
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    @task.assign_attributes(task_params)
    if save_complete_task
      redirect_to task_path(@task), notice: "Task was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @task.destroy
    redirect_to tasks_path, notice: "Task was successfully deleted."
  end

  private

  # The new task page explains this and links to verification.
  def require_verified_email
    redirect_to new_task_path unless current_user.email_verified
  end

  # Looks the task up among the signed-in user's own tasks, so a task that
  # belongs to someone else is a 404 rather than something they can change.
  def set_own_task
    @task = current_user.tasks.find(params[:id])
  end

  # Saves the task only if it has a title and a body, and says what is missing.
  def save_complete_task
    @task.validate
    @task.errors.add(:title, :blank) if @task.title.blank?
    @task.errors.add(:body, :blank) if @task.body.blank?
    @task.errors.empty? && @task.save
  end

  def task_params
    params.require(:task).permit(:title, :description, :status, :visibility, :body, :due_date, :completed)
  end

  def set_view_mode
    if params[:view].present? && %w[grid list].include?(params[:view])
      session[:view_mode] = params[:view]
    end

    @view_mode = session[:view_mode] || "grid"
  end
end
