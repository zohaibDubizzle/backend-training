module Api
  module V1
    class SessionsController < ApplicationController
      def create
        user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

        if user
          render json: {
            token: user.generate_token_for(:api),
            expires_in: 12.hours.to_i,
            user: { id: user.id, email: user.email, dealer_id: user.dealer_id }
          }, status: :created
        else
          render_error(:unauthorized, "Invalid email or password")
        end
      end
    end
  end
end
