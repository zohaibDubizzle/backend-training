module Api
  module V1
    class CarsController < ApplicationController
      include Paginatable

      before_action :require_login!, only: %i[create update destroy]
      before_action :set_car, only: %i[update destroy]
      after_action :verify_authorized, except: :index
      after_action :verify_policy_scoped, only: %i[index show]

      rescue_from ActiveRecord::StaleObjectError, with: :stale_car

      def index
        cars = policy_scope(Car).includes(:dealer).order(:id)
        cars = cars.search(params[:q]) if params[:q].present?
        cars = cars.where(make: params[:make]) if params[:make].present?
        cars = cars.cheaper_than(params[:max_price].to_i) if params[:max_price].present?
        cars, meta = paginate(cars)

        render json: { data: cars.map { |car| CarSerializer.new(car) }, meta: meta }
      end

      def show
        car = policy_scope(Car).find(params[:id])
        authorize car

        render json: CarSerializer.new(car)
      end

      def create
        car = current_user.dealer.cars.new(car_params)
        authorize car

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
        authorize @car
      end

      def car_params
        params.require(:car).permit(:make, :model, :year, :price_cents, :status, :lock_version)
      end

      def stale_car
        current = Car.includes(:dealer).find(@car.id)
        render_error(:conflict, "Car was changed by someone else, reload and try again", current: CarSerializer.new(current).as_json)
      end
    end
  end
end
