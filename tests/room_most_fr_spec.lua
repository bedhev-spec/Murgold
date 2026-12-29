-- 999999g has room everywhere in French, in both looks, see room_support. Run from the repository root: python tests/run_tests.py
local room = dofile("tests/room_support.lua")
room("frFR", nil, true)
room("frFR", "forever", true)
print("ok")
