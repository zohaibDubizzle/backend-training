class CreateInspections < ActiveRecord::Migration[8.0]
  def change
    create_table :inspections do |t|
      t.references :car, null: false, foreign_key: true
      t.string :result, null: false
      t.integer :score, null: false
      t.datetime :inspected_at, null: false

      t.timestamps
    end
  end
end