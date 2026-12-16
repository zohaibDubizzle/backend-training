module Api
  module V1
    class InspectionWebhooksController < ApplicationController
      before_action :verify_signature!

      def create
        InspectionWebhookJob.perform_later(request.raw_post)
        head :ok
      end

      private

      def verify_signature!
        valid = WebhookSignature.valid?(
          body: request.raw_post,
          timestamp: request.headers["X-Webhook-Timestamp"],
          signature: request.headers["X-Webhook-Signature"]
        )
        render_error(:unauthorized, "Invalid signature") unless valid
      end
    end
  end
end
