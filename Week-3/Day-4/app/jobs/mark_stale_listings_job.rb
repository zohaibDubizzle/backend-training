class MarkStaleListingsJob < ApplicationJob
  queue_as :default

  def perform
    count = Car.going_stale.update_all(stale_at: Time.current)
    Rails.logger.info("MarkStaleListingsJob marked #{count} cars as stale")
    count
  end
end
