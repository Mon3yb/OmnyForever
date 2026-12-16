-- Run from the Module folder:  luajit tests/run.lua  (or test.ps1 at the repo root for everything)
package.path = "./tests/?.lua;" .. package.path
local H = require("harness")
dofile("tests/snacks_spec.lua")
dofile("tests/buffs_spec.lua")
dofile("tests/format_spec.lua")
dofile("tests/layout_spec.lua")
dofile("tests/view_spec.lua")
H.finish()
