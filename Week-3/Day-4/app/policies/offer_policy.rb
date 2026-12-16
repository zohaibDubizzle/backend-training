class OfferPolicy < ApplicationPolicy
  def create?
    user.nil? || user.dealer_id != record.car.dealer_id
  end

  def accept?
    user.present? && record.car.dealer_id == user.dealer_id
  end
end
