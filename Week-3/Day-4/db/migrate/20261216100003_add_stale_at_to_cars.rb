class AddStaleAtToCars < ActiveRecord::Migration[8.1]
  def change
    add_column :cars, :stale_at, :datetime
  end
end
