class AddIdempotencyKeyToOffers < ActiveRecord::Migration[8.1]
  def change
    add_column :offers, :idempotency_key, :string
    add_column :offers, :request_fingerprint, :string
    add_index :offers, :idempotency_key, unique: true
  end
end
