module Api
  module V1
    class DealersController < ApplicationController
      include Paginatable

      def index
        dealers, meta = paginate(Dealer.includes(:users).order(:id))
        cars_count = Car.where(dealer_id: dealers.map(&:id)).group(:dealer_id).count

        data = dealers.map do |dealer|
          DealerSerializer.new(dealer, cars_count: cars_count.fetch(dealer.id, 0))
        end

        render json: { data: data, meta: meta }
      end
    end
  end
end
