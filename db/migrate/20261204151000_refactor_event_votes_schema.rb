# frozen_string_literal: true

class RefactorEventVotesSchema < ActiveRecord::Migration[8.1]
  def change
    %i[ event_user_votes event_vote_counts ].each do |table|
      reversible do |dir|
        dir.up   { change_column table, :event_id, :bigint, using: "event_id::bigint", null: false }
        dir.down { change_column table, :event_id, :string, using: "event_id::text", null: false }
      end

      add_foreign_key table, :events, on_delete: :cascade
    end

    remove_column :event_vote_counts, :total_votes_count, :integer, default: 0, null: false
  end
end
 