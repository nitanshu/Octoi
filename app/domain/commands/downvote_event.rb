# app/domain/commands/downvote_event.rb
module Commands
    class DownvoteEvent < ::Command
      attribute :event_id, :string
      attribute :clerk_user_id, :string
  
      validates :event_id, presence: true
      validates :clerk_user_id, presence: true
    end
  end