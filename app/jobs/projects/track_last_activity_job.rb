# frozen_string_literal: true

module Projects
  class TrackLastActivityJob < ApplicationJob
    queue_as :default

    def perform(project_id)
      Project.find_by(id: project_id)&.track_last_activity
    end
  end
end
