module Api
  module V1
    class SessionsController < ApplicationController
      skip_before_action :authenticate!, only: :create

      def create
        user = User.unscoped_across_organisations do
          User.active.find_by(email: params[:email].to_s.strip.downcase)
        end

        # One message for a wrong address and a wrong password alike, so the
        # response cannot be used to find out who has an account here.
        return unauthenticated unless user&.authenticate(params[:password].to_s)

        render json: { token: AuthToken.issue(user), user: serialize(user) }
      end

      def destroy
        # Tokens are stateless and short-lived; the client drops it. Kept so
        # the frontend has one honest place to call, rather than pretending a
        # server-side session exists.
        head :no_content
      end

      def show
        render json: { user: serialize(current_user) }
      end

      private

      def serialize(user)
        {
          id: user.id, name: user.name, email: user.email, role: user.role,
          organisation: { id: user.organisation.id, name: user.organisation.name }
        }
      end
    end
  end
end
