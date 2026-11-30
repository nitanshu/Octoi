# frozen_string_literal: true

class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.string :source, null: false, default: "billetto"
      t.string :external_id, null: false
      t.string :title, null: false
      t.text :description
      t.string :state
      t.datetime :starts_at, null: false
      t.datetime :ends_at
      t.string :url
      t.string :image_url
      t.string :currency, limit: 3
      t.jsonb :venue, null: false, default: {}
      t.jsonb :organiser, null: false, default: {}
      t.datetime :last_synced_at

      t.timestamps
    end

    add_index :events, [ :source, :external_id ], unique: true
    add_index :events, :starts_at
    add_index :events, :state
    add_check_constraint :events, "ends_at IS NULL OR ends_at >= starts_at", name: "events_ends_at_after_starts_at"
  end
end
