# frozen_string_literal: true

module Notes
  module LiveBroadcastable
    extend ActiveSupport::Concern

    included do
      after_create_commit -> { broadcast_live(:create) }
      after_update_commit -> { broadcast_live(:update) }, if: :saved_change_to_note?
    end

    private

    def broadcast_live(action)
      return if system? || internal? || noteable_id.blank?

      ::Notes::BroadcastLiveNoteJob.perform_later(id, action.to_s)
    end
  end
end
