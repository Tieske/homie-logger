#!/usr/bin/env bash

export HOMIELOGGER_MQTT_URI="mqtt://synology"
# export HOMIELOGGER_APPLOG_LOGLEVEL="info"      # default: "INFO"; this tool's own operational logging (stderr)
export HOMIELOGGER_LOG_LOGLEVEL="debug"          # default: "INFO"; forwarded $log messages
# export HOMIELOGGER_LOG_LOGGER="console"        # default: "console"; also "file", "rsyslog", "socket", "email", ...
# export HOMIELOGGER_LOG_DESTINATION="stdout"    # default: "stdout" for this tool (LuaLogging itself defaults to "stderr")
# export HOMIELOGGER_LOG_LOGPATTERN="%date %level %message\n" # see logging.envconfig for more HOMIELOGGER_LOG_<OPTION> passthrough options


podman build --no-cache --progress plain --tag docker.io/tieske/homie-logger:dev .
# podman image push docker.io/tieske/homie-logger:dev

# an unset -e var is simply not passed to the container (not even empty), so
# these can all stay enabled; only the export lines above switch them on/off
# podman run -it --rm \
#     -e HOMIELOGGER_MQTT_URI \
#     -e HOMIELOGGER_APPLOG_LOGLEVEL \
#     -e HOMIELOGGER_LOG_LOGLEVEL \
#     -e HOMIELOGGER_LOG_LOGGER \
#     -e HOMIELOGGER_LOG_DESTINATION \
#     -e HOMIELOGGER_LOG_LOGPATTERN \
#     tieske/homie-logger:dev
