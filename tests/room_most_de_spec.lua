-- 999999g has room everywhere in German, in both looks, see room_support. Run from the repository root: python tests/run_tests.py
local room = dofile("tests/room_support.lua")
room("deDE", nil, true)
room("deDE", "forever", true)
print("ok")
