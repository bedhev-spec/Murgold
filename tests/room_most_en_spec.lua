-- 999999g has room everywhere in English, in both looks, see room_support. Run from the repository root: python tests/run_tests.py
local room = dofile("tests/room_support.lua")
room("enUS", nil, true)
room("enUS", "forever", true)
print("ok")
