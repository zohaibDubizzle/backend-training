class InspectionSerializer
  def initialize(inspection)
    @inspection = inspection
  end

  def as_json(*)
    {
      id: @inspection.id,
      car_id: @inspection.car_id,
      result: @inspection.result,
      score: @inspection.score,
      inspected_at: @inspection.inspected_at
    }
  end
end
