# frozen_string_literal: true

module Cli
  class FollowService
    def initialize(namespace, noteable, user)
      @namespace = namespace
      @noteable = noteable
      @user = user
    end

    def event_for_note(note_id)
      note = @noteable.notes.where(system: false).includes(:author, :noteable).find_by(id: note_id)
      return unless note && note.author_id != @user.id && visible?(note)

      event_for(note)
    end

    private

    def visible?(note)
      return false unless Ability.allowed?(@user, :read_note, note)
      return true unless note.internal?

      Ability.allowed?(@user, :read_internal_note, note.noteable)
    end

    def event_for(note)
      event = {
        type: note.reply? ? 'reply' : 'note',
        id: note.id,
        discussion_id: (note.discussion_id.presence || note.id).to_s,
        noteable_type: note.noteable_type,
        noteable_iid: note.noteable.iid,
        author: author_for(note.author),
        body: note.note,
        internal: note.internal?,
        created_at: note.created_at.iso8601
      }
      event[:position] = note.position.to_h.merge(line_code: note.line_code) if note.is_a?(DiffNote)
      event
    end

    def author_for(author)
      {
        username: author.username,
        name: author.name,
        access_level: Gitlab::Access.human_access_with_none(@namespace.max_member_access_for_user(author))
      }
    end
  end
end
