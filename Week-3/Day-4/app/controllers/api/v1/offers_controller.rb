module Api
  module V1
    class OffersController < ApplicationController
      before_action :require_login!, only: :accept
      after_action :verify_authorized

      def create
        car = policy_scope(Car).find(params[:car_id])
        offer = car.offers.new(offer_params.merge(idempotency_key: idempotency_key, request_fingerprint: fingerprint(car)))
        authorize offer

        existing = idempotency_key && Offer.find_by(idempotency_key: idempotency_key)
        return replay(existing, car) if existing

        if offer.save
          render json: OfferSerializer.new(offer), status: :created
        else
          render_error(:unprocessable_content, "Validation failed", offer.errors.to_hash)
        end
      rescue ActiveRecord::RecordNotUnique
        replay(Offer.find_by!(idempotency_key: idempotency_key), car)
      end

      def accept
        offer = Offer.includes(:car).find(params[:id])
        authorize offer

        result = AcceptOffer.call(offer)

        if result.status == :accepted
          render json: OfferSerializer.new(result.offer)
        else
          render_error(:conflict, "Offer can no longer be accepted", offer_status: result.offer.status)
        end
      end

      private

      def offer_params
        params.require(:offer).permit(:buyer_name, :amount_cents)
      end

      def idempotency_key
        request.headers["Idempotency-Key"].presence
      end

      def fingerprint(car)
        Digest::SHA256.hexdigest([car.id, offer_params.to_h.sort].to_json)
      end

      def replay(offer, car)
        if offer.request_fingerprint != fingerprint(car)
          return render_error(:unprocessable_content, "Idempotency-Key was already used with different data")
        end

        response.headers["Idempotent-Replayed"] = "true"
        render json: OfferSerializer.new(offer), status: :created
      end
    end
  end
end
