#!/usr/bin/env bash

export HOMIELOGGER_MQTT_URI="mqtt://synology"
export HOMIELOGGER_LOG_LOGLEVEL="debug"


podman build --no-cache --progress plain --tag docker.io/tieske/homie-logger:dev .
# podman image push docker.io/tieske/homie-logger:dev

# podman run -it --rm \
#     -e HOMIELOGGER_MQTT_URI \
#     -e HOMIELOGGER_LOG_LOGLEVEL \
#     tieske/homie-logger:dev
