# frozen_string_literal: true

# ======================================================
# Contains code from GitLab FOSS (MIT Licensed)
# Copyright (c) GitLab Inc.
# See .licenses/Gisia/others/gitlab-foss.dep.yml for full license
# ======================================================

# rubocop:disable Gitlab/NamespacedClass
require 'device_detector'

module Gitlab
  class SafeDeviceDetector < ::DeviceDetector
    USER_AGENT_MAX_SIZE = 1024

    def initialize(agent)
      super(agent)
      @user_agent = user_agent && user_agent[0..USER_AGENT_MAX_SIZE]
    end
  end
end

# rubocop:enable Gitlab/NamespacedClass
