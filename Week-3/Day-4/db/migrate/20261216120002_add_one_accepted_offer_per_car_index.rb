class AddOneAcceptedOfferPerCarIndex < ActiveRecord::Migration[8.1]
  def change
    add_index :offers, :car_id, unique: true, where: "status = 'accepted'", name: "index_offers_one_accepted_per_car"
  end
end
