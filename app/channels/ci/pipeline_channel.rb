# frozen_string_literal: true

module Ci
  class PipelineChannel < ApplicationCable::Channel
    def subscribed
      stream_name = Turbo::StreamsChannel.verified_stream_name(params[:signed_stream_name])
      pipeline = stream_name && GlobalID::Locator.locate(stream_name.split(':').first)

      if pipeline.is_a?(Ci::Pipeline) && Ability.allowed?(current_user, :read_pipeline, pipeline.project)
        stream_from stream_name
      else
        reject
      end
    end
  end
end
