# frozen_string_literal: true

module Notes
  class BaseChannel < ApplicationCable::Channel
    periodically :validate_noteable_access, every: 10.minutes

    def subscribed
      reject
    end

    private

    attr_reader :noteable

    def validate_noteable_access
      return unless noteable

      @noteable = noteable.class.find_by(id: noteable.id)
      stop_all_streams unless noteable && can_read_noteable?(cache: false)
    end

    def can_read_noteable?(cache: true)
      Ability.allowed?(current_user, :"read_#{noteable.to_ability_name}", noteable, cache: cache)
    end
  end
end
