class CreatePriceAlerts < ActiveRecord::Migration[8.1]
  def change
    create_table :price_alerts do |t|
      t.references :car, null: false, foreign_key: true
      t.string :email, null: false
      t.timestamps
    end
    add_index :price_alerts, [:car_id, :email], unique: true
  end
end
