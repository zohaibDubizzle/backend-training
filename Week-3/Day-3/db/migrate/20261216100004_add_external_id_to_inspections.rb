class AddExternalIdToInspections < ActiveRecord::Migration[8.1]
  def change
    add_column :inspections, :external_id, :string
    add_index :inspections, :external_id, unique: true
  end
end
