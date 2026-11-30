# app/domain/commands/upvote_event.rb
module Commands
    class UpvoteEvent < ::Command
      attribute :event_id, :string
      attribute :clerk_user_id, :string
  
      validates :event_id, presence: true
      validates :clerk_user_id, presence: true
    end
  end