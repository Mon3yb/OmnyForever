-- Run from the Module folder:  luajit tests/run.lua  (or test.ps1 at the repo root for everything)
package.path = "./tests/?.lua;" .. package.path
local H = require("harness")
dofile("tests/due_spec.lua")
dofile("tests/cooldowns_spec.lua")
dofile("tests/book_spec.lua")
dofile("tests/icons_spec.lua")
dofile("tests/text_spec.lua")
H.finish()
