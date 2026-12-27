local bc = require "busted-copas"
local connect = require "busted-luamqttt.connect"
local FakeBroker5 = require "busted-luamqttt.fake_broker5"



describe("homie-logger", function()

  local homie_logger
  local broker

  before_each(function()
    homie_logger = require "homie-logger"
    broker = FakeBroker5.new()
  end)


  after_each(function()
    broker:stop()
  end)



  describe("run()", function()

    local function fake_logger(logged)
      local logger = {}
      for _, level in ipairs({ "debug", "info", "warn", "error", "fatal" }) do
        logger[level] = function(self, message) -- luacheck: ignore self
          table.insert(logged, { level = level, message = message })
        end
      end
      return logger
    end


    it("subscribes to $log topics and forwards a matching message to the logger",
    bc.timeout(2, function()
      local logged = {}

      local client = homie_logger.run{
        mqtt_uri = "fake-broker", -- ignored; overridden by mqtt_client_opts.connector below
        logger = fake_logger(logged),
        mqtt_client_opts = {
          id = "homie-logger-under-test",
          version = 5,
          connector = broker:connector(),
        },
      }
      finally(function() client:shutdown() end)

      local connected, subscribed = false, false
      client:on("connect", function() connected = true end)
      client:on("subscribe", function() subscribed = true end)
      bc.wait(function() return connected end)
      bc.wait(function() return subscribed end)

      local device = connect(broker, "my-device", { version = 5 })
      finally(function() device:shutdown() end)

      device:publish{ topic = "homie/5/my-device/$log/warn", payload = "battery low" }

      bc.wait(function() return #logged > 0 end)
      assert.same({ { level = "warn", message = "[my-device] battery low" } }, logged)
    end))


    it("ignores a $log message with an unrecognized level, without blocking valid ones after it",
    bc.timeout(2, function()
      local logged = {}

      local client = homie_logger.run{
        mqtt_uri = "fake-broker",
        logger = fake_logger(logged),
        mqtt_client_opts = {
          id = "homie-logger-under-test",
          version = 5,
          connector = broker:connector(),
        },
      }
      finally(function() client:shutdown() end)

      local connected, subscribed = false, false
      client:on("connect", function() connected = true end)
      client:on("subscribe", function() subscribed = true end)
      bc.wait(function() return connected end)
      bc.wait(function() return subscribed end)

      local device = connect(broker, "my-device", { version = 5 })
      finally(function() device:shutdown() end)

      device:publish{ topic = "homie/5/my-device/$log/verbose", payload = "too chatty" }
      device:publish{ topic = "homie/5/my-device/$log/info", payload = "all good" }

      bc.wait(function() return #logged > 0 end)
      assert.same({ { level = "info", message = "[my-device] all good" } }, logged)
    end))


    it("defaults the MQTT client id to identify this tool and its version",
    bc.timeout(2, function()
      local client = homie_logger.run{
        mqtt_uri = "fake-broker",
        logger = fake_logger({}),
        mqtt_client_opts = {
          version = 5,
          connector = broker:connector(),
        },
      }
      finally(function() client:shutdown() end)

      assert.matches("^homie%-logger%-v" .. homie_logger._VERSION:gsub("%.", "%%.") .. "%-%x+$",
                      client.opts.id)
    end))

  end)

end)
