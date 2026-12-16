module Api
  module V1
    class StatsController < ApplicationController
      def show
        stats = CarStats.new

        data = Rails.cache.fetch(stats.cache_key, expires_in: 12.hours) do
          stats.to_h
        end

        render json: data
      end
    end
  end
end
