#!/usr/bin/env lua

--- CLI application.
-- Description goes here.
-- @script homie-logger
-- @usage
-- # start the application from a shell
-- homie-logger --some --options=here

print("Welcome to the homie-logger CLI, echoing arguments:")
for i, val in ipairs(arg) do
  print(i .. ":", val)
end
