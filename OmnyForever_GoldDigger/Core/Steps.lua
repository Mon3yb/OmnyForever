-- GoldDigger: the values a setting's - and + step through (pure).
local _, ns = ...

local Steps = {}
ns.Steps = Steps

-- The next of `steps` (numbers, ascending) from `value`, up (`direction` 1)
-- or down (-1); `value` itself at the end.
function Steps.Next(steps, value, direction)
  local from, to = 1, #steps
  if direction < 0 then from, to = to, from end
  for i = from, to, direction do
    if (steps[i] - value) * direction > 0 then return steps[i] end
  end
  return value
end
