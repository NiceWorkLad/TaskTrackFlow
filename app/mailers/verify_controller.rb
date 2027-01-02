class VerifyController < ApplicationController
  before_action :authenticate_user!

  # Counted by email, so a new PIN or a new account doesn't give more tries.
  rate_limit to: 10, within: 24.hours, only: :update, by: -> { current_user.email },
             with: -> { redirect_to verify_path, alert: "Too many tries. Please wait a day and request a new PIN." }

  # skip_before_action :redirect_if_unverified
  def new
    @user = current_user
  end

  def create
    current_user.deliver_pin!
    redirect_to verify_path, notice: "A new PIN has been sent to your email address."
  end

  def edit
    @user = current_user
  end

  def update
    code = params.require(:user).values_at(:pin_0, :pin_1, :pin_2, :pin_3).join
    @user = current_user

    if current_user.pin_sent_at.blank? || Time.current > current_user.pin_sent_at.advance(minutes: 15)
      flash.now[:alert] = "Your PIN has expired. Please request another."
      render :edit
    elsif code.to_i == current_user.pin
      current_user.update_attribute(:email_verified, true)
      redirect_to root_url, notice: "Your email address has been verified!"
    else
      flash.now[:alert] = "The code you entered is invalid."
      render :edit
    end
  end
end
