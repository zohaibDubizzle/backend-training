module Api
  module V1
    class CarsController < ApplicationController
      include Paginatable

      before_action :set_car, only: %i[show update destroy]

      def index
        cars, meta = paginate(Car.includes(:dealer).order(:id))

        render json: { data: cars.map { |car| CarSerializer.new(car) }, meta: meta }
      end

      def show
        render json: CarSerializer.new(@car)
      end

      def create
        car = Car.new(car_params)

        if car.save
          render json: CarSerializer.new(car), status: :created, location: api_v1_car_url(car)
        else
          render_error(:unprocessable_content, "Validation failed", car.errors.to_hash)
        end
      end

      def update
        if @car.update(car_params)
          render json: CarSerializer.new(@car)
        else
          render_error(:unprocessable_content, "Validation failed", @car.errors.to_hash)
        end
      end

      def destroy
        @car.destroy!
        head :no_content
      end

      private

      def set_car
        @car = Car.find(params[:id])
      end

      def car_params
        params.require(:car).permit(:make, :model, :year, :price_cents, :status, :dealer_id)
      end
    end
  end
end
