# frozen_string_literal: true

module Notes
  module CliBroadcastable
    extend ActiveSupport::Concern

    included do
      after_create_commit :broadcast_to_cli
    end

    private

    def broadcast_to_cli
      return if system? || noteable_id.blank?

      ::Cli::NotesChannel.broadcast_note(self)
    end
  end
end
