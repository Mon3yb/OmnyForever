-- Run from the Module folder:  luajit tests/run.lua  (or test.ps1 at the repo root for everything)
package.path = "./tests/?.lua;" .. package.path
local H = require("harness")
dofile("tests/margin_spec.lua")
dofile("tests/usual_spec.lua")
dofile("tests/text_spec.lua")
dofile("tests/settings_spec.lua")
dofile("tests/columns_spec.lua")
H.finish()
