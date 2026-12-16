module Api
  module V1
    class DealerCarsController < ApplicationController
      def index
        dealer = Dealer.find(params[:dealer_id])

        cars = policy_scope(dealer.cars).available.order(:id)
        cars = cars.where(make: params[:make]) if params[:make].present?
        cars = cars.cheaper_than(params[:max_price].to_i) if params[:max_price].present?

        Rails.logger.info("SQL: #{cars.to_sql}")

        render json: cars.includes(:dealer).map { |car| CarSerializer.new(car) }
      end
    end
  end
end
