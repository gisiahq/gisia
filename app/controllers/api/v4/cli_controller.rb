# frozen_string_literal: true

module API
  module V4
    class CliController < ::API::V4::UserBaseController
      def ping
        render formats: [:text], content_type: 'text/markdown'
      end
    end
  end
end
