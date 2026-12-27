#!/usr/bin/env lua

--- CLI application.
-- Subscribes to Homie 5 `$log` topics across an MQTT domain, and forwards
-- each message into LuaLogging. Configuration is entirely through
-- environment variables.
-- @script homie-logger
-- @usage
-- # required: the MQTT broker to connect to
-- export HOMIELOGGER_MQTT_URI="mqtt://broker.local"
--
-- # optional: configures LuaLogging, see LuaLogging's `logging.envconfig`
-- export HOMIELOGGER_LOG_LOGLEVEL="info"      # default: "INFO"
-- export HOMIELOGGER_LOG_LOGGER="console"     # default: "console"
-- export HOMIELOGGER_LOG_DESTINATION="stdout" # default: "stdout" (LuaLogging defaults to "stderr")
--
-- homie-logger

-- a long-running process writing log lines should not sit on a full stdio
-- buffer: flush after every line, same as a terminal would, even when
-- stdout is redirected to a file/pipe (the normal case for this tool).
io.stdout:setvbuf("line")

local homie_logger = require "homie-logger"

if arg[1] == "--help" or arg[1] == "-h" then
  print("homie-logger: subscribes to Homie 5 $log topics and forwards them to LuaLogging")
  print("Configuration is through environment variables; see the project README.")
  os.exit(0)
end

if arg[1] == "--version" then
  print(homie_logger._VERSION)
  os.exit(0)
end

local mqtt_uri = os.getenv("HOMIELOGGER_MQTT_URI")
if not mqtt_uri then
  io.stderr:write("environment variable HOMIELOGGER_MQTT_URI not set\n")
  os.exit(1)
end

-- requiring 'copas' before 'mqtt'/'mqtt.loop' makes those pick the Copas loop
local copas = require "copas"
require("logging.rsyslog").copas() -- ensure copas is used, if the rsyslog target gets selected

local envconfig = require "logging.envconfig"
local ok, err = envconfig.set_default_settings("HOMIELOGGER_LOG")
if not ok then
  io.stderr:write(err, "\n")
  os.exit(1)
end

local logger_name, logger_opts = envconfig.get_default_settings()
if logger_name == "console"
   and not os.getenv("HOMIELOGGER_LOG_LOGGER")
   and not os.getenv("HOMIELOGGER_LOG_DESTINATION") then
  -- this is a log-*viewing* tool; default its console output to stdout,
  -- overriding LuaLogging's own "stderr" default. Still fully overridable
  -- through HOMIELOGGER_LOG_DESTINATION.
  logger_opts.destination = "stdout"
end

local logger = assert(require("logging." .. logger_name)(logger_opts))
require("logging").defaultLogger(logger)

homie_logger.run{
  mqtt_uri = mqtt_uri,
  logger = logger,
}

copas.loop()
