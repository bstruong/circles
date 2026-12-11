# frozen_string_literal: true

# Gate Mission Control with Devise via ApplicationController (same as the rest of
# Circles UI). Disable built-in HTTP Basic so /jobs is never a second open door.
# Set on the module directly: engine copies config.mission_control.jobs only in
# before_initialize, which runs before this file.
MissionControl::Jobs.base_controller_class = "ApplicationController"
MissionControl::Jobs.http_basic_auth_enabled = false
