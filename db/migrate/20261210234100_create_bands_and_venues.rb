class CreateBandsAndVenues < ActiveRecord::Migration[8.0]
  def change
    create_table :bands do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :name, null: false
      t.string :city, null: false
      t.string :genre, null: false
      t.integer :members, null: false, default: 1
      t.text :bio
      t.timestamps
    end
    add_index :bands, :city
    add_index :bands, :genre

    create_table :venues do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :name, null: false
      t.string :city, null: false
      t.integer :capacity, null: false
      t.text :bio
      t.timestamps
    end
    add_index :venues, :city
  end
end
