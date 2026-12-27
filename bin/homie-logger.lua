#!/usr/bin/env lua

--- CLI application.
-- Subscribes to Homie 5 `$log` topics across an MQTT domain, and forwards
-- each message into LuaLogging. Configuration is entirely through
-- environment variables.
--
-- Uses two independent loggers: this script's own operational messages
-- (MQTT connect/subscribe/reconnect, startup errors) always go to
-- stderr, while the Homie `$log` messages this tool exists to forward go
-- to stdout by default -- so the two can be told apart, piped, or
-- redirected separately.
-- @script homie-logger
-- @usage
-- # required: the MQTT broker to connect to
-- export HOMIELOGGER_MQTT_URI="mqtt://broker.local"
--
-- # optional: this script's own operational log level (always stderr)
-- export HOMIELOGGER_APPLOG_LOGLEVEL="info" # default: "INFO"
--
-- # optional: configures LuaLogging for the forwarded $log messages,
-- # see LuaLogging's `logging.envconfig`
-- export HOMIELOGGER_LOG_LOGLEVEL="info"      # default: "INFO"
-- export HOMIELOGGER_LOG_LOGGER="console"     # default: "console"
-- export HOMIELOGGER_LOG_DESTINATION="stdout" # default: "stdout" (LuaLogging defaults to "stderr")
--
-- homie-logger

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
if not mqtt_uri or mqtt_uri == "" then
  io.stderr:write("environment variable HOMIELOGGER_MQTT_URI not set\n")
  os.exit(1)
end

-- requiring 'copas' before 'mqtt'/'mqtt.loop' makes those pick the Copas loop
local copas = require "copas"
require("logging.rsyslog").copas() -- ensure copas is used, if the rsyslog target gets selected

local logging = require "logging"

local VALID_LOG_LEVELS = {
  DEBUG = true, INFO = true, WARN = true, ERROR = true, FATAL = true, OFF = true,
}

-- this script's own operational logger: MQTT connect/subscribe/reconnect
-- messages, and anything luamqtt logs internally (it picks up whatever
-- LuaLogging's default logger is, at the moment 'mqtt' first gets
-- required below). Deliberately a plain, fixed console-to-stderr logger,
-- not the envconfig-driven one below (which only supports being
-- configured once per process) -- this is diagnostic noise, not the
-- tool's actual output.
local app_log_level = (os.getenv("HOMIELOGGER_APPLOG_LOGLEVEL") or "INFO"):upper()
if not VALID_LOG_LEVELS[app_log_level] then
  io.stderr:write("invalid HOMIELOGGER_APPLOG_LOGLEVEL: '" .. app_log_level .. "'\n")
  os.exit(1)
end
local app_logger = assert(
  require("logging.console"){ destination = "stderr", logLevel = app_log_level })
logging.defaultLogger(app_logger)

-- the Homie $log messages this tool exists to forward
local envconfig = require "logging.envconfig"
local ok, err = envconfig.set_default_settings("HOMIELOGGER_LOG")
if not ok then
  io.stderr:write(err, "\n")
  os.exit(1)
end

local logger_name, logger_opts = envconfig.get_default_settings()
if not os.getenv("HOMIELOGGER_LOG_LOGLEVEL") then
  -- envconfig's own un-set fallback is LuaLogging's module-wide default
  -- (DEBUG); this tool's documented default is INFO instead.
  logger_opts.logLevel = logging.INFO
end
if logger_name == "console"
   and not os.getenv("HOMIELOGGER_LOG_LOGGER")
   and not os.getenv("HOMIELOGGER_LOG_DESTINATION") then
  -- this is a log-*viewing* tool; default its console output to stdout,
  -- overriding LuaLogging's own "stderr" default. Still fully overridable
  -- through HOMIELOGGER_LOG_DESTINATION.
  logger_opts.destination = "stdout"
end

local logger = assert(require("logging." .. logger_name)(logger_opts))

homie_logger.run{
  mqtt_uri = mqtt_uri,
  logger = logger,
}

copas.loop()
