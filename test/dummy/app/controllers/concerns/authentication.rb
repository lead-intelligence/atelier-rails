module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**)
      skip_before_action(:require_authentication, **)
    end
  end

  private

  def require_authentication
    redirect_to main_app.new_session_path unless cookies.signed[:session_id]
  end

  def start_new_session_for(user)
    user.sessions.create!.tap { |session| cookies.signed.permanent[:session_id] = { value: session.id, httponly: true } }
  end
end
