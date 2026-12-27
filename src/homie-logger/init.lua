--- Homie 5 `$log` aggregator.
--
-- Subscribes to Homie 5 `$log` topics across an MQTT domain and forwards
-- each message into LuaLogging.
--
-- @copyright Copyright (c) 2026-2026 Thijs Schreijer
-- @author Thijs Schreijer
-- @license MIT, see `LICENSE.md`.

local M = {}
M._VERSION = "0.0.1"
M._COPYRIGHT = "Copyright (c) 2026-2026 Thijs Schreijer"
M._DESCRIPTION = "Homie logger that catches Homie5 logs of mqtt and logs them to stdout " ..
                 "(or elsewhere)"



-- matches the device-id and level segments of a Homie 5 `$log` topic,
-- e.g. "homie/5/my-device/$log/warn"
local LOG_TOPIC_PATTERN = "^homie/5/([^/]+)/%$log/([^/]+)$"

local VALID_LEVELS = {
  debug = true,
  info = true,
  warn = true,
  error = true,
  fatal = true,
}



--- Parses an incoming MQTT topic/payload as a Homie 5 `$log` message.
-- @tparam string topic the MQTT topic the message arrived on
-- @tparam string payload the message payload
-- @treturn[1] string device_id
-- @treturn[1] string level one of `"debug"`, `"info"`, `"warn"`, `"error"`, `"fatal"`
-- @treturn[1] string message
-- @treturn[2] nil
-- @treturn[2] string error message, if `topic`/`payload` are not a valid Homie 5 `$log` message
function M.parse_log_message(topic, payload)
  if type(topic) ~= "string" then
    return nil, "expected topic to be a string, got " .. type(topic)
  end

  if type(payload) ~= "string" then
    return nil, "expected payload to be a string, got " .. type(payload)
  end

  local device_id, level = topic:match(LOG_TOPIC_PATTERN)
  if not device_id then
    return nil, "topic is not a Homie 5 $log topic: " .. topic
  end

  if not VALID_LEVELS[level] then
    return nil, "unknown Homie 5 log level '" .. level .. "' in topic: " .. topic
  end

  return device_id, level, payload
end



--- Handles a single incoming MQTT `publish` packet.
-- Logs it through `logger` if (and only if) it is a Homie 5 `$log` message;
-- any other topic is ignored silently. Since the client only ever
-- subscribes to `$log` topics, this should not normally happen, but keeps
-- the function safe to call directly (e.g. from tests) with arbitrary
-- packets.
-- @tparam table packet the MQTT `publish` packet, as handed to a luamqtt
-- `"message"` event handler (uses its `topic` and `payload` fields)
-- @tparam table logger a LuaLogging logger instance
function M.handle_message(packet, logger)
  local device_id, level, message = M.parse_log_message(packet.topic, packet.payload)
  if not device_id then
    return
  end

  logger[level](logger, "[" .. device_id .. "] " .. message)
end



--- Connects to the broker and subscribes to Homie 5 `$log` topics.
-- Registers the client with the copas-backed MQTT loop; does not block or
-- return a value itself; the caller is expected to be running (or about
-- to start) a Copas loop (`copas.loop()`).
-- @tparam table config
-- @tparam string config.mqtt_uri the broker URI (`mqtt://` or `mqtts://`)
-- @tparam table config.logger a LuaLogging logger instance
-- @tparam[opt] table config.mqtt_client_opts extra `mqtt.client` options
-- (e.g. `connector`, for tests); `uri`, `clean`, `reconnect`, and `id` are
-- set by this function unless already present in this table
-- @treturn table the `mqtt.client` instance, already added to the loop
function M.run(config)
  if type(config) ~= "table" then
    error("expected config to be a table, got " .. type(config))
  end

  if type(config.mqtt_uri) ~= "string" then
    error("expected config.mqtt_uri to be a string, got " .. type(config.mqtt_uri))
  end

  if type(config.logger) ~= "table" then
    error("expected config.logger to be a table, got " .. type(config.logger))
  end

  local mqtt = require "mqtt"
  local mqtt_loop = require "mqtt.loop"

  local client_opts = {}
  for k, v in pairs(config.mqtt_client_opts or {}) do
    client_opts[k] = v
  end
  client_opts.uri = client_opts.uri or config.mqtt_uri
  if client_opts.clean == nil then
    client_opts.clean = true
  end
  if client_opts.reconnect == nil then
    client_opts.reconnect = true
  end
  if not client_opts.id then
    -- without this, luamqtt assigns its own generic "luamqtt-v..." id; give
    -- the broker (and its logs) something that identifies this tool and
    -- its version instead. Mirrors luamqtt's own default-id format.
    client_opts.id = ("homie-logger-v%s-%07x"):format(M._VERSION, math.random(0, 0xFFFFFFF))
  end

  local client = mqtt.client(client_opts)

  client:on("connect", function(connack)
    if connack.rc ~= 0 then
      return
    end

    client:subscribe{ topic = "homie/5/+/$log/+" }
  end)

  client:on("message", function(packet)
    client:acknowledge(packet)
    M.handle_message(packet, config.logger)
  end)

  mqtt_loop.add(client)

  return client
end



return M
