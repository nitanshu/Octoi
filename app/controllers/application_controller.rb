class ApplicationController < ActionController::Base
  include Clerk::Authenticatable

  protect_from_forgery with: :null_session

  private

  def authenticate_clerk_user!
    unless clerk.user_id.present?

      render json: { error: "Unauthorized #{clerk.methods}" }, status: :unauthorized
    end
  end

  def current_clerk_user_id
    clerk.user_id
  end
end
