class PriceDrop < ApplicationRecord
  belongs_to :car

  def claim!
    PriceDrop.where(id: id, notified_at: nil).update_all(notified_at: Time.current) == 1
  end

  def release!
    PriceDrop.where(id: id).update_all(notified_at: nil)
  end
end
