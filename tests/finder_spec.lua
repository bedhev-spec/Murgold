-- What a search finds: by place, date and character, in farms, dungeons and sessions. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, farm = T.C, T.same, T.farm
MurgoldDB = nil; T.load(true); local ns = T.ns(); local Finder = ns.Finder
local function moment(y, m, d) return time({ year = y, month = m, day = d, hour = 12 }) end
local function on(id, place, kind, at, more) local run = farm(id, place, kind, 1, 3600, more); run.start, run.stop, run.clock = at, at + 3600, { 0, at }; return run end
local function ids(list) local out = {}; for i, one in ipairs(list) do out[i] = one.id end; return table.concat(out, " ") end

local runs = {
    on(1, "Tanaris", "world", moment(2026, 8, 5)),
    on(2, "Monastère écarlate", "dungeon", moment(2026, 8, 28)),
    on(3, "Berceau-de-l'Hiver", "world", moment(2025, 12, 28), { who = "Hélène Œilnoir" }),
    on(4, "Tanaris", "world", moment(2026, 9, 5), { who = "Hélène Œilnoir" }),
}
MurgoldDB.runs = runs; ns.Run.changed(runs)
for typed, found in pairs({
    [""] = "1 2 3 4", ["   "] = "1 2 3 4", tanaris = "1 4", TANA = "1 4", ecarl = "2", ["ÉCARLATE"] = "2", ["l'hiver"] = "3", ["berceau-de"] = "3", -- a place
    ["28/08"] = "2", ["28/08/2026"] = "2", ["2025"] = "3", ["août"] = "1 2", aout = "1 2", ["décembre"] = "3", ["28 déc"] = "3", ["5 sept"] = "4", ["05/09"] = "4", ["28.08"] = "2", ["28.8"] = "", ["05.09.2026"] = "4", -- a date, however it is typed
    ["hélène"] = "3 4", oeilnoir = "3 4", rexxar = "1 2", ["mok'nathal"] = "1 2", -- a character
    ["tanaris helene"] = "4", ["helene tanaris"] = "4", ["  tanaris   sept "] = "4", ["tanaris décembre"] = "", ["rexxar 28/08 mona"] = "2", -- every word, in any order
    zzz = "", ["%d"] = "", ["["] = "", ["tana.is"] = "", -- nothing here is a pattern
}) do same(ids(Finder.farms(runs, typed)), found, typed) end
same(Finder.farms(runs, nil), runs, "no search, no new list"); same(ids(runs), "1 2 3 4")
-- A name that the game tells later is found
local late = on(5, "Durotar", "world", moment(2026, 7, 2)); late.who = nil; same(#Finder.farms({ late }, "jaina"), 0); late.who = "Jaina"; same(#Finder.farms({ late }, "jaina"), 1)

-- A line of Dungeons: by its name, or when one of its farms has every word; two farms do not share them
MurgoldDB.runs = { on(1, "Uldaman", "dungeon", moment(2026, 8, 5)), on(2, "Uldaman", "dungeon", moment(2026, 9, 5), { who = "Jaina" }), on(3, "Scholomance", "dungeon", moment(2026, 8, 6)) }; ns.Run.changed(MurgoldDB.runs)
local function lines(typed) local out = {}; for i, one in ipairs(Finder.dungeons(ns.Dungeons.list("rate"), typed)) do out[i] = one.place end; table.sort(out); return table.concat(out, " ") end
same(lines(""), "Scholomance Uldaman"); same(lines("ulda"), "Uldaman"); same(lines("août"), "Scholomance Uldaman"); same(lines("jaina"), "Uldaman"); same(lines("jaina sept"), "Uldaman"); same(lines("jaina août"), "", "she was not there in August"); same(lines("rexxar scholo"), "Scholomance")

-- Sessions: also by the places of their farms, of the same character and at that time
local function session(guid, who, at, long) return { rules = 1, guid = guid, who = who, start = at, stop = at + long, from = 0, to = 100, gold = { 60, 100 }, days = { [tonumber(date("%Y%m%d", at))] = { earned = { loot = 100 }, spent = {} } } } end
local base = moment(2026, 8, 10)
local a, b, c = session("Player-1", "Rexxar", base, 7200), session("Player-1", "Rexxar", base + 20000, 7200), session("Player-2", "Jaina", base + 40000, 7200)
MurgoldDB.sessions = { a, b, c }
MurgoldDB.runs = { on(1, "Tanaris", "world", base + 100), on(2, "Uldaman", "dungeon", base + 20100), on(3, "Durotar", "world", base + 40100), on(4, "Scholomance", "dungeon", base + 3700, { guid = "Player-1" }) }; ns.Run.changed(MurgoldDB.runs)
local function found(typed) local out = {}; for _, one in ipairs(Finder.sessions(ns.Sessions.list(), typed)) do out[#out + 1] = one == a and "a" or one == b and "b" or one == c and "c" or "now" end; table.sort(out); return table.concat(out, " ") end
same(found(""), "a b c now"); same(found("tanaris"), "a"); same(found("scholo tanaris"), "a", "two farms of one session"); same(found("ulda"), "b"); same(found("durotar"), "", "a farm of another character"); same(found("jaina"), "c"); same(found("août"), "a b c"); same(found("rexxar ulda 10/08"), "b"); same(found("jaina ulda"), "")
-- A farm that crosses the end of its session is of that session; one that ends as the next begins is not of the next
MurgoldDB.runs[2].start, MurgoldDB.runs[2].stop, MurgoldDB.runs[2].clock = a.stop - 100, b.start, { 0, a.stop - 100 }; ns.Run.changed(MurgoldDB.runs); same(found("ulda"), "a")
-- One paused in the first session and stopped in the second is of the first alone, one that went on is of both. A damaged one is of none, and the others are still found
MurgoldDB.runs[2].stop = b.start + 600; ns.Run.changed(MurgoldDB.runs); same(found("ulda"), "a", "paused")
MurgoldDB.runs[2].clock = { 0, a.stop - 100, 90, b.start + 50 }; ns.Run.changed(MurgoldDB.runs); same(found("ulda"), "a b", "went on")
for _, bad in ipairs({ 7, { 0, "x" }, { 0 } }) do MurgoldDB.runs[2].clock = bad; ns.Run.changed(MurgoldDB.runs); same(found("ulda"), ""); same(found("tanaris"), "a") end
-- What changes is seen at once: a farm deleted, a session deleted, the farm in progress
table.remove(MurgoldDB.runs, 2); ns.Run.changed(MurgoldDB.runs); same(found("ulda"), "")
ns.Sessions.delete(a); same(found("tanaris"), ""); same(found("rexxar"), "b now")
T.world.zone = "Feralas"; SlashCmdList.MURGOLD("rec"); assert(ns.Recorder.current()); C.wait(10); same(found("feralas"), "now"); same(found("feralas tanaris"), "")
-- It may have begun in the session before this one
local live = ns.Recorder.current(); live.clock = { 0, b.stop - 100, 5, time() - 5 }; same(found("feralas"), "b now"); live.clock = { 0, b.stop, 5, time() - 5 }; same(found("feralas"), "now"); live.clock = { 0, b.stop - 100 }; same(found("feralas"), "b", "still paused")
same(#C.reported, 0)
print("ok")
