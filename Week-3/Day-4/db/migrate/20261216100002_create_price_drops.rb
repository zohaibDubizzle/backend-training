class CreatePriceDrops < ActiveRecord::Migration[8.1]
  def change
    create_table :price_drops do |t|
      t.references :car, null: false, foreign_key: true
      t.bigint :old_price_cents, null: false
      t.bigint :new_price_cents, null: false
      t.datetime :notified_at
      t.timestamps
    end
  end
end
