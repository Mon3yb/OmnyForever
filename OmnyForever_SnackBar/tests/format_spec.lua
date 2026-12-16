local H = require("harness")
local ns = H.loadCore()
local Format = ns.Format

print("Format")

H.test("counts", function()
  H.eq({ Format.Count(0), Format.Count(7), Format.Count(999), Format.Count(1000), Format.Count(1250), Format.Count(12345) },
    { "0", "7", "999", "1k", "1.2k", "12k" })
end)

H.test("times on the Bar", function()
  H.eq({ Format.Time(7199), Format.Time(3600), Format.Time(2700), Format.Time(600), Format.Time(545), Format.Time(42),
    Format.Time(-3) }, { "1h59", "1h00", "45m", "10m", "9:05", "0:42", "0:00" })
end)

H.test("times in the tab", function()
  H.eq({ Format.LongTime(7199), Format.LongTime(3600), Format.LongTime(2700), Format.LongTime(42) },
    { "1 h 59 min", "1 h", "45 min", "0:42" })
end)

H.test("settings", function()
  H.eq({ Format.Setting("scale", 120), Format.Setting("size", 36), Format.Setting("warnSeconds", 0),
    Format.Setting("warnSeconds", 120), Format.Setting("lowCount", 3), Format.Setting("lowCount", 0) },
    { "120%", "36 px", "never", "2:00", "at 3", "never" })
end)
