# frozen_string_literal: true

module Notes
  class LiveChannel < BaseChannel
    NOTEABLE_CLASSES = [Issue, Epic, MergeRequest].freeze

    before_subscribe :find_noteable

    def subscribed
      return if subscription_rejected?

      stream_from @stream_name
    end

    private

    def find_noteable
      @stream_name = Turbo::StreamsChannel.verified_stream_name(params[:signed_stream_name])
      return reject if @stream_name.nil?

      noteable_gid = @stream_name.split(':').first
      @noteable = GlobalID::Locator.locate(noteable_gid)
      return reject unless NOTEABLE_CLASSES.any? { |klass| noteable.is_a?(klass) }

      reject unless can_read_noteable?
    rescue ActiveRecord::RecordNotFound
      reject
    end
  end
end
