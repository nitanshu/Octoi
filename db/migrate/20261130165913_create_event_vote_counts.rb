class CreateEventVoteCounts < ActiveRecord::Migration[8.1]
  def change
    create_table :event_vote_counts do |t|
      t.string :event_id, null: false
      t.integer :upvotes_count, null: false, default: 0
      t.integer :downvotes_count, null: false, default: 0
      t.integer :total_votes_count, null: false, default: 0

      t.timestamps
    end
    
    add_index :event_vote_counts, :event_id, unique: true
  end
end
