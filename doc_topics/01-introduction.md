# 1. Introduction

`homie-logger` is a console application that subscribes to
[Homie 5](https://homieiot.github.io/) `$log` topics across an MQTT domain,
and forwards every message it sees into
[LuaLogging](https://lunarmodules.github.io/lualogging/), prefixed with the
device id that sent it.

Homie 5 devices may publish diagnostic messages on
`homie/5/<device-id>/$log/<level>`, where `level` is one of `debug`, `info`,
`warn`, `error` or `fatal`. These are non-retained and meant to be used
sparingly (per the Homie spec, MQTT is not meant to be a logging solution)
-- but there is normally no single place to see them for every device on a
domain at once. `homie-logger` subscribes to `homie/5/+/$log/+` and gives
you exactly that: one process, one log stream, with your choice of
destination.

## 1.1 Installation

```shell
luarocks install homie-logger
```

Or build from source:

```shell
git clone https://github.com/Tieske/homie-logger
cd homie-logger
luarocks make
```

## 1.2 Configuration

Configuration is entirely through environment variables; there are no
command-line flags beyond `--help`/`--version`.

```shell
# required: the MQTT broker to connect to
export HOMIELOGGER_MQTT_URI="mqtt://broker.local"

# for a secure connection, use the "mqtts://" scheme instead (requires
# luasec to be installed; not a hard dependency of this project, see
# "2.6 TLS" below)
export HOMIELOGGER_MQTT_URI="mqtts://user:password@broker.local"
```

There is no default broker: the process fails fast at startup if
`HOMIELOGGER_MQTT_URI` is not set (or set to an empty string).

### 1.2.1 Two loggers: operational (stderr) vs. forwarded (stdout)

This tool uses two independent loggers, so its own operational chatter
never mixes with the actual Homie `$log` messages it forwards:

- **Operational log** (MQTT connect/subscribe/reconnect messages, and
  anything luamqtt logs internally): always goes to stderr, as a plain
  console logger. Only its level is configurable:

  ```shell
  export HOMIELOGGER_APPLOG_LOGLEVEL="info" # default: "INFO"
  ```

- **Forwarded `$log` messages** (this tool's actual output): goes through
  LuaLogging's own
  [`logging.envconfig`](https://lunarmodules.github.io/lualogging/)
  module, using the `HOMIELOGGER_LOG` prefix, and defaults to stdout:

  ```shell
  export HOMIELOGGER_LOG_LOGLEVEL="info"      # default: "INFO"
  export HOMIELOGGER_LOG_LOGGER="console"     # default: "console"; also "file", "rsyslog", "socket", "email", ...
  export HOMIELOGGER_LOG_DESTINATION="stdout" # default: "stdout" for this tool (LuaLogging itself defaults to "stderr")
  ```

  Any option a given LuaLogging appender accepts can be set the same way,
  as `HOMIELOGGER_LOG_<OPTION>`. See `logging.envconfig`'s own
  documentation for the full set of recognized suffixes, and each
  appender's own documentation (`logging.console`, `logging.file`,
  `logging.rsyslog`, ...) for its specific options.

## 1.3 Running it

```shell
homie-logger
```

Each incoming `$log` message is logged at the matching LuaLogging level,
prefixed with the device id that sent it:

```text
Sun Dec 27 19:24:09 2026 WARN [kitchen-sensor] battery low
```

## 1.4 Docker

A `Dockerfile` is included. Build and run it directly, or see `docker.sh`
for a `podman build` example:

```shell
docker build -t homie-logger .
docker run --rm \
    -e HOMIELOGGER_MQTT_URI="mqtt://broker.local" \
    -e HOMIELOGGER_LOG_LOGLEVEL="info" \
    homie-logger
```

## 1.5 Daemonizing

Create the following systemd unit file, `homie-logger.service`:

```ini
[Unit]
Description=Homie 5 $log aggregator
After=network-online.target

[Service]
Environment="HOMIELOGGER_MQTT_URI=mqtt://broker.local"
Environment="HOMIELOGGER_LOG_LOGLEVEL=info"
ExecStart=/usr/local/bin/homie-logger
StandardOutput=inherit
StandardError=inherit
Restart=always
User=homie-logger

[Install]
WantedBy=multi-user.target
```

Then:

- `cp homie-logger.service /lib/systemd/system/` to copy it in place
- `sudo systemctl start homie-logger.service` to start it
- `sudo systemctl status homie-logger.service` to check status
- `sudo systemctl enable homie-logger.service` to enable it on system start
