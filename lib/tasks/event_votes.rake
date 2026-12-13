# frozen_string_literal: true

namespace :event_votes do
  desc "Rebuild EventUserVote and EventVoteCount read models from Rails Event Store"
  task rebuild: :environment do
    result = EventVotes::Rebuild.new.call
    puts "Rebuilt event votes (processed=#{result.processed_count}, skipped=#{result.skipped_count}, user_votes=#{result.user_votes_count}, vote_counts=#{result.vote_counts_count})"
  end
end
