# CHANGELOG

## Versioning

This library is versioned based on Semantic Versioning ([SemVer](https://semver.org/)).

#### Version scoping

The scope of what is covered by the version number excludes:

- error messages; the text of the messages can change, unless specifically documented.

#### Releasing new versions

- create a release branch
- update the changelog below
- update version and copyright-years in `./LICENSE.md` and `./src/homie-logger/init.lua` (in doc-comments
  header, and in module constants)
- create a new rockspec and update the version inside the new rockspec:<br/>
  `cp homie-logger-scm-1.rockspec ./rockspecs/homie-logger-X.Y.Z-1.rockspec`
- test: run `make test` and `make lint`
- clean and render the docs: run `make clean` and `make docs`
- commit the changes as `release X.Y.Z`
- push the commit, and create a release PR
- after merging tag the release commit with `X.Y.Z`
- upload to LuaRocks:<br/>
  `luarocks upload ./rockspecs/homie-logger-X.Y.Z-1.rockspec --api-key=ABCDEFGH`
- test the newly created rock:<br/>
  `luarocks install homie-logger`

## Version history

### Unreleased

- `homie-logger`: subscribes to Homie 5 `$log` topics
  (`homie/5/<device-id>/$log/<level>`) across an MQTT domain, and forwards
  each message into LuaLogging, prefixed with the device id. Configuration
  is entirely through environment variables (`HOMIELOGGER_MQTT_URI`,
  `HOMIELOGGER_LOG_*`). This tool's own operational messages (MQTT
  connect/subscribe/reconnect) go to a separate stderr logger
  (`HOMIELOGGER_APPLOG_LOGLEVEL`), kept apart from the forwarded `$log`
  messages on stdout.
