module Atelier
  class EntriesController < ::ApplicationController
    allow_unauthenticated_access

    def show
      if (user = ::User.from_atelier_token(params[:token], key: ENV.fetch("ATELIER_ENTER_KEY")))
        start_new_session_for user
        redirect_to main_app.root_path
      else
        redirect_to main_app.new_session_path, alert: t(".alert")
      end
    end
  end
end
