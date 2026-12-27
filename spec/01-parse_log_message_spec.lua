describe("homie-logger", function()

  local homie_logger

  before_each(function()
    homie_logger = require "homie-logger"
  end)



  describe("parse_log_message()", function()

    it("parses a valid $log topic and payload", function()
      local device_id, level, message = homie_logger.parse_log_message(
        "homie/5/my-device/$log/warn", "battery low")

      assert.equals("my-device", device_id)
      assert.equals("warn", level)
      assert.equals("battery low", message)
    end)


    it("accepts every valid Homie 5 log level", function()
      for _, level in ipairs({ "debug", "info", "warn", "error", "fatal" }) do
        local device_id, parsed_level = homie_logger.parse_log_message(
          "homie/5/my-device/$log/" .. level, "a message")

        assert.equals("my-device", device_id)
        assert.equals(level, parsed_level)
      end
    end)


    it("rejects a topic with an unrecognized level", function()
      local device_id, err = homie_logger.parse_log_message(
        "homie/5/my-device/$log/verbose", "a message")

      assert.is_nil(device_id)
      assert.is_string(err)
    end)


    it("rejects a topic that is not a $log topic", function()
      local device_id, err = homie_logger.parse_log_message(
        "homie/5/my-device/$state", "ready")

      assert.is_nil(device_id)
      assert.is_string(err)
    end)


    it("rejects a non-string topic", function()
      local device_id, err = homie_logger.parse_log_message(nil, "a message")

      assert.is_nil(device_id)
      assert.is_string(err)
    end)


    it("rejects a non-string payload", function()
      local device_id, err = homie_logger.parse_log_message(
        "homie/5/my-device/$log/info", nil)

      assert.is_nil(device_id)
      assert.is_string(err)
    end)

  end)



  describe("handle_message()", function()

    local logged
    local fake_logger

    before_each(function()
      logged = {}
      fake_logger = function()
        local logger = {}
        for _, level in ipairs({ "debug", "info", "warn", "error", "fatal" }) do
          logger[level] = function(self, message) -- luacheck: ignore self
            table.insert(logged, { level = level, message = message })
          end
        end
        return logger
      end
    end)



    it("logs a $log message at the matching level, prefixed with the device id", function()
      homie_logger.handle_message(
        { topic = "homie/5/my-device/$log/error", payload = "sensor out of range" },
        fake_logger())

      assert.same({ { level = "error", message = "[my-device] sensor out of range" } }, logged)
    end)


    it("ignores a packet whose topic is not a $log topic", function()
      homie_logger.handle_message(
        { topic = "homie/5/my-device/$state", payload = "ready" },
        fake_logger())

      assert.same({}, logged)
    end)

  end)

end)
