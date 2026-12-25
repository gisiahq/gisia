# frozen_string_literal: true

module Ci
  class BroadcastPipelineProgressJob < ApplicationJob
    queue_as :default

    DEBOUNCE = 1.second

    def self.schedule(pipeline_id)
      return unless Rails.cache.write(debounce_key(pipeline_id), true, unless_exist: true, expires_in: DEBOUNCE)

      set(wait: DEBOUNCE).perform_later(pipeline_id)
    end

    def self.debounce_key(pipeline_id)
      "ci:pipeline_progress_broadcast:#{pipeline_id}"
    end
    private_class_method :debounce_key

    def perform(pipeline_id)
      pipeline = Ci::Pipeline.find_by_id(pipeline_id)
      return unless pipeline

      Turbo::StreamsChannel.broadcast_render_to(
        pipeline, :progress,
        partial: 'projects/pipelines/live_update',
        locals: { pipeline: pipeline }
      )
    end
  end
end
