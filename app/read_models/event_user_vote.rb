# frozen_string_literal: true

class EventUserVote < ApplicationRecord
  belongs_to :event

  validates :event_id, :clerk_user_id, :direction, presence: true
  validates :clerk_user_id, uniqueness: { scope: :event_id }
  validates :direction, inclusion: { in: %w[upvote downvote] }
end
