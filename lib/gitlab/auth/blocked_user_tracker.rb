# frozen_string_literal: true

# ======================================================
# Contains code from GitLab FOSS (MIT Licensed)
# Copyright (c) GitLab Inc.
# See .licenses/Gisia/others/gitlab-foss.dep.yml for full license
#
# Modifications and additions copyright (c) 2025-present Liuming Tan
# Licensed under AGPLv3 - see LICENSE file in this repository
# ======================================================

module Gitlab
  module Auth
    class BlockedUserTracker
      def initialize(user, auth)
        @user = user
        @auth = auth
      end

      def log_activity!
        return unless @user.blocked?

        Gitlab::AppLogger.info <<~INFO
          "Failed login for blocked user: user=#{@user.username} ip=#{@auth.request.ip}")
        INFO

        # SystemHooksService.new.execute_hooks_for(@user, :failed_login)
      rescue TypeError
      end
    end
  end
end
