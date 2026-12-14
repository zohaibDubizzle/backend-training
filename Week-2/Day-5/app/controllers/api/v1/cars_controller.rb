module Api
  module V1
    class CarsController < ApplicationController
      PER_PAGE = 10
      MAX_PER_PAGE = 50

      before_action :set_car, only: %i[show update destroy]

      def index
        page = [params.fetch(:page, 1).to_i, 1].max
        per_page = params.fetch(:per_page, PER_PAGE).to_i.clamp(1, MAX_PER_PAGE)

        total = Car.count
        cars = Car.includes(:dealer).order(:id).limit(per_page).offset((page - 1) * per_page)

        render json: {
          data: cars.map { |car| CarSerializer.new(car) },
          meta: {
            page: page,
            per_page: per_page,
            total: total,
            total_pages: (total / per_page.to_f).ceil
          }
        }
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
