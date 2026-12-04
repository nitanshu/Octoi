# frozen_string_literal: true

module Api
  class EventVotesController < ApplicationController
    include Api::EventVoting

    before_action :authenticate_clerk_user!

    def upvote
      execute_vote(Commands::UpvoteEvent)
    end

    def downvote
      execute_vote(Commands::DownvoteEvent)
    end
  end
end
