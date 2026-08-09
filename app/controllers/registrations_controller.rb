class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_registration_path, alert: "試行が多すぎます。しばらく待ってからお試しください。" }

  def new
    @user = User.new
  end

  def create
    @user = User.new(registration_params)

    if @user.save
      start_new_session_for @user
      redirect_to after_authentication_url, notice: "ようこそ。旅をはじめましょう。"
    else
      render :new, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    # 重複はDBの一意索引が止める（User に uniqueness 検証は置いていない）
    @user.errors.add(:email_address, "はすでに登録されています")
    render :new, status: :unprocessable_content
  end

  private
    def registration_params
      params.expect(user: [ :email_address, :password ])
    end
end
