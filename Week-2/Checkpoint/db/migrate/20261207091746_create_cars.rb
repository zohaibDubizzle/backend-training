class CreateCars < ActiveRecord::Migration[8.0]
  def change
    create_table :cars do |t|
      t.string :make, null: false
      t.string :model, null: false
      t.integer :year, null: false
      t.bigint :price_cents, null: false
      t.string :status, null: false, default: "available"

      t.timestamps
    end
  end
end
