class InspectionWebhookJob < ApplicationJob
  queue_as :default

  discard_on JSON::ParserError, ActiveRecord::RecordInvalid

  def perform(raw_body)
    data = JSON.parse(raw_body)
    event_id = data.fetch("event_id")
    return if Inspection.exists?(external_id: event_id)

    car = Car.find_by(id: data["car_id"])
    return Rails.logger.warn("Inspection webhook #{event_id}: car #{data['car_id']} not found") if car.nil?

    car.inspections.create!(
      external_id: event_id,
      result: data["result"],
      score: data["score"],
      inspected_at: data["inspected_at"]
    )
  rescue ActiveRecord::RecordNotUnique
    nil
  end
end
