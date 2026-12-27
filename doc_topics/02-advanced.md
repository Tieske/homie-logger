# 2. Advanced topics

## 2.1 What gets logged

Only `$log` is forwarded. Homie 5 also defines `$alert` (retained,
per-device) and `$broadcast` (controller-to-all-devices); neither is
forwarded by this version. `$alert` in particular would need different
handling if it ever is: subscribing fresh means the broker immediately
replays every currently-active alert, which `$log`'s own
"non-retained, used sparingly" nature doesn't have to account for.

The MQTT root is hardcoded to `"homie"` (i.e. this subscribes to
`homie/5/+/$log/+`); it is not configurable in this version. There is also
no way to restrict which devices are watched -- every device under that
root is included.

## 2.2 Testing

This project's test suite runs under
[busted-copas](https://github.com/Tieske/busted-copas) (configured as the
`lua` engine in `.busted`), so Copas owns the loop and Busted's own runner
executes inside it.

`spec/01-parse_log_message_spec.lua` tests the pure topic/payload parsing
and logging-dispatch logic directly, with no MQTT or network involved.
`spec/02-run_spec.lua` exercises the real `mqtt.client`/`mqtt.loop` wiring
against an in-process fake broker, via
[busted-luamqttt](https://github.com/Tieske/busted-luamqttt)'s
`FakeBroker5` (MQTT v5.0, matching Homie 5) -- no real sockets, no real
broker process, but the actual wire protocol and wildcard-topic matching
luamqtt itself uses. `spec/03-cli_spec.lua` spawns the installed
`homie-logger` binary as a subprocess to check its fail-fast startup
validation (a missing/empty broker URI, an invalid
`HOMIELOGGER_APPLOG_LOGLEVEL`).

What none of the above can exercise is `bin/homie-logger.lua`'s split
between its own operational logger (stderr) and the forwarded `$log`
messages (stdout) -- that only shows up once a real `mqtt.client` is
actually running and luamqtt's own logging picks up whichever logger is
the LuaLogging default at that moment. That was verified manually,
against a real local Mosquitto broker: operational connect/subscribe
messages landed on stderr, the forwarded message alone on stdout.

A fake broker cannot catch everything, though -- see the next section.

## 2.3 Why log output needs to flush promptly

This is a long-running process whose entire purpose is to make log lines
visible promptly, and its stdout is normally redirected to a file, a
pipe, or a container runtime's log capture -- never a terminal, where Lua
would default to line-buffering on its own. Without a flush, a line can
sit in Lua's fully-buffered stdio until the buffer fills or the process
exits.

LuaLogging's console appender flushes after every write (as of
[lualogging 1.8.3](https://github.com/lunarmodules/lualogging)), which is
why this project requires at least that version. It is also why this
matters more than it might for another tool: since this process has no
signal handler for a graceful shutdown (see "2.5 Why there is no graceful
shutdown" below), a line that hasn't flushed yet can be lost outright, not
just delayed.

This was caught only by an actual end-to-end run against a real local
broker, before lualogging 1.8.3 existed -- the fake-broker tests above
never touch real stdio, so they could not have surfaced it.

## 2.4 TLS

`mqtts://` works if [luasec](https://github.com/lunarmodules/luasec) is
installed, but it is not pulled in as a dependency of this project --
matching the rest of the Homie 5 Lua ecosystem (neither `homie5.lua` nor
`homie-p1` declares it as a dependency either). Install it yourself if you
need an encrypted connection.

## 2.5 Why there is no graceful shutdown

Earlier designs considered trapping `SIGINT`/`SIGTERM` to disconnect
cleanly on exit, using [luaposix](https://github.com/luaposix/luaposix).
That was dropped: `luaposix` is not available on Windows, while everything
else this project depends on (Copas, luamqtt) is cross-platform. The
process simply exits on `Ctrl-C`/`kill`, with no special cleanup -- auto-
reconnect is still enabled for ordinary network drops during normal
operation, just not for a deliberate shutdown.

## 2.6 Future direction

Reading or changing a device's own log verbosity -- the
[`homie-log/1/0`](https://github.com/Tieske/homie5-device-profiles/blob/main/docs/cap-log.md)
capability that `homie5.lua`-based devices implement -- is a natural next
step for a tool like this, but is not built here. A fuller, interactive
console utility (listing devices, selecting one, viewing and changing its
log level) has been discussed as a possible future, more general-purpose
companion tool, but has no settled design yet.
