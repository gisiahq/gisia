# frozen_string_literal: true

module Cli
  class NotesChannel < ::Notes::BaseChannel
    def self.broadcasting_for_noteable(noteable_type, noteable_id)
      "cli:notes:#{noteable_type}:#{noteable_id}"
    end

    def self.broadcast_note(note)
      ActionCable.server.broadcast(broadcasting_for_noteable(note.noteable_type, note.noteable_id), { note_id: note.id })
    end

    before_subscribe :find_noteable

    def subscribed
      return if subscription_rejected?

      service = ::Cli::FollowService.new(@namespace, noteable, current_user)

      stream_from self.class.broadcasting_for_noteable(noteable.class.name, noteable.id), coder: ActiveSupport::JSON do |message|
        event = service.event_for_note(message['note_id'])
        transmit(event) if event
      end
    end

    private

    def find_noteable
      return reject unless current_user

      @namespace = Namespace.find_by_id_or_path(params[:namespace_id]) if params[:namespace_id].present?
      @noteable = locate_noteable if @namespace

      reject unless noteable && can_read_noteable?
    end

    def locate_noteable
      iid = params[:noteable_iid]
      case params[:noteable_type]
      when 'Issue' then Issue.find_by(namespace_id: @namespace.id, iid: iid)
      when 'Epic' then Epic.find_by(namespace_id: @namespace.id, iid: iid)
      when 'MergeRequest' then @namespace.project_namespace? && @namespace.project.merge_requests.find_by(iid: iid)
      end
    end
  end
end
