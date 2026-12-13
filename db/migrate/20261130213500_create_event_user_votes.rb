class CreateEventUserVotes < ActiveRecord::Migration[8.1]
  def change
    create_table :event_user_votes do |t|
      t.string :event_id, null: false
      t.string :clerk_user_id, null: false
      t.string :direction, null: false

      t.timestamps
    end

    add_index :event_user_votes, [ :event_id, :clerk_user_id ], unique: true
  end
end
