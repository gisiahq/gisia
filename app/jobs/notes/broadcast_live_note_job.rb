# frozen_string_literal: true

module Notes
  class BroadcastLiveNoteJob < ApplicationJob
    queue_as :default

    ACTIONS = %w[create update].freeze

    def perform(note_id, action)
      return unless ACTIONS.include?(action)

      note = Note.find_by(id: note_id)
      return if note.nil? || note.system? || note.internal? || note.noteable.nil?

      Turbo::StreamsChannel.broadcast_render_to(
        note.noteable, :notes,
        partial: "projects/notes/live_#{action}",
        locals: { note: note }
      )
    end
  end
end
