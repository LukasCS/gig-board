class CreateSlotsAndBookings < ActiveRecord::Migration[8.0]
  def change
    # A date a venue offers for a show.
    create_table :slots do |t|
      t.references :venue, null: false, foreign_key: true
      t.date :date, null: false
      t.integer :fee_clp, null: false, default: 0
      t.string :notes
      t.timestamps
    end
    add_index :slots, [:venue_id, :date], unique: true
    add_index :slots, :date

    # A band asking for a slot, or a venue inviting a band to one.
    create_table :bookings do |t|
      t.references :slot, null: false, foreign_key: true
      t.references :band, null: false, foreign_key: true
      t.date :date, null: false # copied from the slot, for the band's one-show-a-day rule
      t.string :initiated_by, null: false # "band" or "venue"
      t.string :status, null: false, default: "pending"
      t.text :message
      t.timestamps
    end
    add_index :bookings, [:slot_id, :band_id], unique: true

    # The database itself guarantees no double booking, even under concurrent
    # requests: a slot has at most one accepted booking, and a band at most
    # one accepted booking per date.
    add_index :bookings, :slot_id, unique: true, where: "status = 'accepted'",
              name: "one_accepted_booking_per_slot"
    add_index :bookings, [:band_id, :date], unique: true, where: "status = 'accepted'",
              name: "one_accepted_booking_per_band_per_date"
  end
end
