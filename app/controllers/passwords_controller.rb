class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token, only: %i[ edit update ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_password_path, alert: "試行が多すぎます。しばらく待ってからお試しください。" }

  def new
  end

  def create
    if user = User.find_by(email_address: params[:email_address])
      PasswordsMailer.reset(user).deliver_later
    end

    # そのアドレスが登録済みかを漏らさないため、存在しない場合も同じ文面を返す
    redirect_to new_session_path, notice: "そのメールアドレスが登録されていれば、再設定用のメールを送りました。"
  end

  def edit
  end

  def update
    if @user.update(params.permit(:password, :password_confirmation))
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "パスワードを再設定しました。"
    else
      redirect_to edit_password_path(params[:token]), alert: "パスワードが一致しませんでした。"
    end
  end

  private
    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token])
    rescue ActiveSupport::MessageVerifier::InvalidSignature
      redirect_to new_password_path, alert: "再設定用リンクが無効か、有効期限が切れています。"
    end
end
