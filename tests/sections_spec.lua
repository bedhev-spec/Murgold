-- The sections of a long list: by date, by place, and how they fill the pages. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, farm = T.C, T.same, T.farm
MurgoldDB = nil; T.load(true); local ns = T.ns(); local Sections = ns.Sections
local HOUR, DAY = 3600, 86400
local function moment(y, m, d, h) return time({ year = y, month = m, day = d, hour = h or 12 }) end
local function at(when) C.clock = when - math.floor(C.now); same(time(), when) end
local function ended(id, stop, place, kind, more) local run = farm(id, place or "Tanaris", kind or "world", 1, 600, more); run.start, run.stop = stop - 600, stop; return run end
local function show(all) local out = {}; for i, of in ipairs(all) do local ids = {}; for j, one in ipairs(of.list) do ids[j] = one.id end; out[i] = of.name .. (of.how ~= "" and "  " .. of.how or "") .. ": " .. table.concat(ids, " ") end; return table.concat(out, " | ") end

-- By date: by the moment a farm ended, and for a month by the one it began, as its line says. The border of each section, on both sides
local now = moment(2026, 12, 28); at(now)
same(show(Sections.of({ ended(1, now), ended(2, now - HOUR + 1), ended(3, now - HOUR), ended(4, now - DAY + 1), ended(5, now - DAY), ended(6, now - 7 * DAY + 1), ended(7, now - 7 * DAY), ended(8, moment(2026, 12, 1, 0) + 600), ended(9, moment(2026, 12, 1, 0) + 599), ended(10, moment(2025, 12, 28)) }, "date")),
    "Dernière heure: 1 2 | Récent: 3 4 | Cette semaine: 5 6 | Décembre 2026: 7 8 | Novembre 2026: 9 | Décembre 2025: 10")
-- What is in progress is in the last hour, however long ago it began; a clock that was ahead too
local live = ended(1, now - 40 * DAY); live.stop = nil; same(show(Sections.of({ live }, "date", live)), "Dernière heure: 1"); local session = ended(2, now - 3 * DAY); same(show(Sections.of({ session }, "date", session)), "Dernière heure: 2"); same(show(Sections.of({ session }, "date")), "Cette semaine: 2"); same(show(Sections.of({ ended(3, now + 5 * DAY) }, "date")), "Dernière heure: 3")
-- The order of a column is kept inside a section; the sections keep theirs
local old, new, more = ended(1, now - 40 * DAY), ended(2, now - 60), ended(3, now - 41 * DAY); same(show(Sections.of({ old, new, more }, "date")), "Dernière heure: 2 | Novembre 2026: 1 3"); same(show(Sections.of({ more, old, new }, "date")), "Dernière heure: 2 | Novembre 2026: 3 1")
-- The same farm later: it goes down
at(now + 2 * HOUR); same(show(Sections.of({ new }, "date")), "Récent: 2"); at(now + 60 * DAY); same(show(Sections.of({ new }, "date")), "Décembre 2026: 2"); at(now)
same(#Sections.of({}, "date"), 0)

-- By place: the last place first; a dungeon alone and in a group apart, and never with a zone of the same name
local group = { party = { 0, 600 } }
MurgoldDB.runs = { ended(1, now - 9 * DAY), ended(2, now - 8 * DAY, "Uldaman", "dungeon"), ended(3, now - 7 * DAY, "Uldaman", "dungeon", group), ended(4, now - 6 * DAY, "Uldaman"), ended(5, now - 5 * DAY, "Uldaman", "dungeon"), ended(6, now - 4 * DAY) }; ns.Run.changed(MurgoldDB.runs)
local r = MurgoldDB.runs; same(show(Sections.of({ r[6], r[5], r[4], r[3], r[2], r[1] }, "place")), "Tanaris: 6 1 | Uldaman  ·  seul: 5 2 | Uldaman: 4 | Uldaman  ·  en groupe: 3")
same(show(Sections.of({ r[1], r[2], r[6] }, "place")), "Tanaris: 1 6 | Uldaman  ·  seul: 2", "by its newest farm, wherever that is in the list")
local running = ended(7, now, "Uldaman", "dungeon"); running.stop = nil; same(show(Sections.of({ running, r[5], r[6] }, "place", running)), "Uldaman  ·  seul: 7 5 | Tanaris: 6")

-- A wing that is not known yet has a section of its own, not the one of the finished farms without a boss
local bare, going = ended(8, now - 9 * DAY, "Monastère écarlate", "dungeon", { instance = 189, boss = {} }), ended(9, now, "Monastère écarlate", "dungeon", { instance = 189, boss = {} }); going.stop = nil; MurgoldDB.runs = { bare }; ns.Run.changed(bare)
same(show(Sections.of({ going, bare }, "place", going)), "Monastère écarlate  ·  seul: 9 | Monastère écarlate, autres farms  ·  seul: 8"); going.boss = { { t = 1, id = 448, name = "Hérode" } }; ns.Run.changed(going); same(show(Sections.of({ going, bare }, "place", going)), "Monastère écarlate, Hérode  ·  seul: 9 | Monastère écarlate, autres farms  ·  seul: 8")

-- The pages. A full one has eight lines at most and always its bands; nothing is lost, nothing is twice
local function made(...) local all = {}; for i, count in ipairs({ ... }) do all[i] = { key = i, name = "S" .. i, list = {} }; for j = 1, count do all[i].list[j] = i * 1000 + j end end; return all end
local function shape(pages) local out = {}; for i, parts in ipairs(pages) do local page = {}; for j, part in ipairs(parts) do page[j] = part.of.key .. (part.more and "+" or "") .. ":" .. part.from .. "-" .. part.to end; out[i] = table.concat(page, " ") end; return table.concat(out, " / ") end
same(shape(Sections.pages(made(), {})), "", "one empty page"); same(#Sections.pages(made(), {}), 1)
same(shape(Sections.pages(made(7), {})), "1:1-7"); same(shape(Sections.pages(made(8), {})), "1:1-7 / 1+:8-8"); same(shape(Sections.pages(made(15), {})), "1:1-7 / 1+:8-14 / 1+:15-15")
same(shape(Sections.pages(made(6, 3), {})), "1:1-6 / 2:1-3", "never a band alone at the foot"); same(shape(Sections.pages(made(6, 3), { true })), "1:1-0 2:1-3"); same(shape(Sections.pages(made(5, 3), {})), "1:1-5 2:1-1 / 2+:2-3"); same(shape(Sections.pages(made(6, 3), { false, true })), "1:1-6 2:1-0", "a closed one fits there")
same(#Sections.pages(made(unpack((function() local all = {}; for i = 1, 14 do all[i] = 5 end; return all end)())), setmetatable({}, { __index = function() return true end })), 1, "fourteen closed ones on a page"); same(shape(Sections.pages(made(unpack((function() local all = {}; for i = 1, 15 do all[i] = 1 end; return all end)())), setmetatable({}, { __index = function() return true end }))):match("/ (.*)"), "15:1-0")
math.randomseed(7)
for _ = 1, 400 do
    local counts, folded = {}, {}; for i = 1, math.random(0, 12) do counts[i], folded[i] = math.random(1, 20), math.random(3) == 1 or nil end
    local all = made(unpack(counts)); local pages, seen, last = Sections.pages(all, folded), {}, 0
    for index, parts in ipairs(pages) do
        local foot = 0
        for _, part in ipairs(parts) do
            assert(part.y >= foot, "over another"); foot = part.y + Sections.BAND + (part.to - part.from + 1) * Sections.ROW; assert(foot <= 452, "below the page")
            assert(part.of.key == last and part.more or part.of.key == last + 1 and not part.more, "in order"); last = part.of.key
            assert(folded[last] and part.to == 0 or not folded[last] and part.to >= part.from, "a band without a line")
            for i = part.from, part.to do local one = part.of.list[i]; assert(not seen[one]); seen[one] = true; same(Sections.find(pages, last, i), index) end
            if not part.more then same(Sections.find(pages, last), index) end
        end
    end
    for i, count in ipairs(counts) do for j = 1, count do assert((seen[i * 1000 + j] or false) == not folded[i], "each line once, none of a closed one") end end
end
same(Sections.find(Sections.pages(made(3), {}), "gone"), nil); same(Sections.find(Sections.pages(made(3), { true }), 1, 2), nil, "in a closed one")
print("ok")
