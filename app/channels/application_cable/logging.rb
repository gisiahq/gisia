# frozen_string_literal: true

# ======================================================
# Contains code from GitLab FOSS (MIT Licensed)
# Copyright (c) GitLab Inc.
# See .licenses/Gisia/others/gitlab-foss.dep.yml for full license
# ======================================================

module ApplicationCable
  module Logging
    private

    def notification_payload(_)
      super.merge!(
        Labkit::Fields::CORRELATION_ID => request.request_id,
        user_id: current_user&.id,
        username: current_user&.username,
        remote_ip: request.remote_ip,
        ua: request.env['HTTP_USER_AGENT']
      )
    end
  end
end
