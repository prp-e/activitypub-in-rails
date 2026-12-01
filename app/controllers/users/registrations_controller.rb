module Users
  class RegistrationsController < Devise::RegistrationsController
    before_action :permit_username, only: :create

    def destroy
      head :method_not_allowed
    end

    private

    def permit_username
      devise_parameter_sanitizer.permit(:sign_up, keys: [ :username ])
    end
  end
end
