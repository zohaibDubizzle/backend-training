class AddMakePriceIndexToCars < ActiveRecord::Migration[8.1]
  def change
    add_index :cars, [:make, :price_cents]
  end
end
