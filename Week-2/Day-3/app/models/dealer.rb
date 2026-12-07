class Dealer < ApplicationRecord
  has_many :cars, dependent: :restrict_with_error

  validates :name, :city, :phone, presence: true
end