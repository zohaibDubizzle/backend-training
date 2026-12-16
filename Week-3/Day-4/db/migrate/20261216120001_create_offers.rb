class CreateOffers < ActiveRecord::Migration[8.1]
  def change
    create_table :offers do |t|
      t.references :car, null: false, foreign_key: true
      t.string :buyer_name, null: false
      t.bigint :amount_cents, null: false
      t.string :status, null: false, default: "open"
      t.timestamps
    end

    add_check_constraint :offers, "amount_cents > 0", name: "offers_amount_cents_positive"
    add_check_constraint :offers, "status IN ('open', 'accepted', 'rejected')", name: "offers_status_valid"
  end
end
