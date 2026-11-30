# app/read_models/event_user_vote.rb
class EventUserVote < ApplicationRecord
    validates :event_id, :clerk_user_id, :direction, presence: true
    validates :direction, inclusion: { in: %w[upvote downvote] }
  end