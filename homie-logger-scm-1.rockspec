local package_name = "homie-logger"
local package_version = "scm"
local rockspec_revision = "1"
local github_account_name = "Tieske"
local github_repo_name = "homie-logger"


package = package_name
version = package_version.."-"..rockspec_revision

source = {
  url = "git+https://github.com/"..github_account_name.."/"..github_repo_name..".git",
  branch = (package_version == "scm") and "main" or nil,
  tag = (package_version ~= "scm") and package_version or nil,
}

description = {
  summary = "Homie logger that catches Homie5 logs of mqtt and logs them to stdout (or elsewhere)",
  detailed = [[
    Homie logger that catches Homie5 logs of mqtt and logs them to stdout (or elsewhere)
  ]],
  license = "MIT",
  homepage = "https://github.com/"..github_account_name.."/"..github_repo_name,
}

dependencies = {
  "lua >= 5.2, < 5.6",
  "luamqttt >= 1.0.4",
  "copas >= 4.12",
  "lualogging >= 1.8.3, < 2",
}

build = {
  type = "builtin",

  modules = {
    ["homie-logger.init"] = "src/homie-logger/init.lua",
  },

  install = {
    bin = {
      ["homie-logger"] = "bin/homie-logger.lua",
    }
  },

  copy_directories = {
    -- can be accessed by `luarocks homie-logger doc` from the commandline
    "docs",
  },
}
