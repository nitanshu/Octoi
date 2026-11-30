# frozen_string_literal: true

class EventsController < ApplicationController
  def index
    @events = Event.chronological
  end
end
