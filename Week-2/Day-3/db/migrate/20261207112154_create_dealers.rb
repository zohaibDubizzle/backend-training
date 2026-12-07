class CreateDealers < ActiveRecord::Migration[8.0]
  def change
    create_table :dealers do |t|
      t.string :name, null: false
      t.string :city, null: false
      t.string :phone, null: false

      t.timestamps
    end
    add_index :dealers, :city
  end
end
