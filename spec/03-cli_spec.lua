describe("bin/homie-logger.lua", function()

  it("fails fast with a clear message when HOMIELOGGER_MQTT_URI is not set", function()
    local handle = io.popen("env -u HOMIELOGGER_MQTT_URI homie-logger 2>&1; echo EXIT:$?")
    local output = handle:read("*a")
    handle:close()

    assert.matches("HOMIELOGGER_MQTT_URI", output)
    assert.matches("EXIT:1", output)
  end)


  it("fails fast with a clear message when HOMIELOGGER_MQTT_URI is empty", function()
    local handle = io.popen("HOMIELOGGER_MQTT_URI= homie-logger 2>&1; echo EXIT:$?")
    local output = handle:read("*a")
    handle:close()

    assert.matches("HOMIELOGGER_MQTT_URI", output)
    assert.matches("EXIT:1", output)
  end)


  it("fails fast with a clear message when HOMIELOGGER_APPLOG_LOGLEVEL is invalid", function()
    local handle = io.popen(
      "HOMIELOGGER_MQTT_URI=mqtt://broker.invalid " ..
      "HOMIELOGGER_APPLOG_LOGLEVEL=not-a-level homie-logger 2>&1; echo EXIT:$?")
    local output = handle:read("*a")
    handle:close()

    assert.matches("HOMIELOGGER_APPLOG_LOGLEVEL", output)
    assert.matches("EXIT:1", output)
  end)

end)
