class CarPolicy < ApplicationPolicy
  def show?
    record.status == "available" || owner?
  end

  def create?
    user.present?
  end

  def update?
    owner?
  end

  def destroy?
    owner?
  end

  private

  def owner?
    user.present? && record.dealer_id == user.dealer_id
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      available = scope.where(status: "available")
      return available unless user

      available.or(scope.where(dealer_id: user.dealer_id))
    end
  end
end
