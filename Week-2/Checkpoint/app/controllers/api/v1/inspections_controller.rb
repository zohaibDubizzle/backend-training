module Api
  module V1
    class InspectionsController < ApplicationController
      include Paginatable

      before_action :set_car

      def index
        inspections, meta = paginate(@car.inspections.order(inspected_at: :desc, id: :desc))

        render json: { data: inspections.map { |inspection| InspectionSerializer.new(inspection) }, meta: meta }
      end

      def show
        inspection = @car.inspections.find(params[:id])

        render json: InspectionSerializer.new(inspection)
      end

      def create
        inspection = @car.inspections.new(inspection_params)

        if inspection.save
          render json: InspectionSerializer.new(inspection), status: :created,
                 location: api_v1_car_inspection_url(@car, inspection)
        else
          render_error(:unprocessable_content, "Validation failed", inspection.errors.to_hash)
        end
      end

      private

      def set_car
        @car = Car.find(params[:car_id])
      end

      def inspection_params
        params.require(:inspection).permit(:result, :score, :inspected_at)
      end
    end
  end
end
