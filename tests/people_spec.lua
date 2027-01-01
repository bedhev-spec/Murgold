-- Who is shown apart on the page of all characters, and in which colour. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, HOUR = T.C, T.same, T.HOUR
local DAY = 24 * HOUR
MurgoldDB = { v = 1 }; T.load(true)
local ns = T.ns()
local People, sum = ns.People, ns.Purse.sum

-- A history of all characters by hand: each { name, days since its first session, gold now, earned, spent, when it was played last }
local function history(...)
    local people = {}
    for _, one in ipairs({ ... }) do
        local name, ago, gold, up, down, played = unpack(one, 1, 6)
        people["Player-" .. name] = { ses = { who = name, guid = "Player-" .. name, start = played or 0 }, first = 1000000 - ago, open = gold and gold - (up or 0) + (down or 0), close = gold, earned = { loot = up }, spent = { repair = down } }
    end
    return { people = people }
end
local function told(list) local parts = {}; for i, one in ipairs(list) do parts[i] = one.name .. "=" .. one.tint end; return table.concat(parts, " ") end
local function look(...) local of = People.of(history(...)); return told(of.shown) .. " / " .. told(of.rows), of end

-- The colours follow the first session, the list follows the gold; up to four have one
same(look({ "A", 1, 10 }), "A=who1 / A=who1")
same(look({ "A", 9, 10 }, { "B", 5, 90 }), "A=who1 B=who2 / B=who2 A=who1")
same(look({ "A", 9, 10 }, { "B", 5, 90 }, { "C", 7, 50 }, { "D", 1, 0 }), "A=who1 C=who2 B=who3 D=who4 / B=who3 C=who2 A=who1")
-- One overtakes another: only the list changes
same(look({ "A", 9, 95 }, { "B", 5, 90 }, { "C", 7, 50 }, { "D", 1, 0 }), "A=who1 C=who2 B=who3 D=who4 / A=who1 B=who3 C=who2")
-- The same gold, then the same first session too: always the same order
for _ = 1, 5 do same(look({ "B", 5, 0 }, { "A", 5, 0 }, { "C", 9, 0 }), "C=who1 A=who2 B=who3 / C=who1 A=who2 B=who3") end

same(look({ "A", 5, 0 }, { "B", 5, 0 }, { "C", 9, 0 }), "C=who1 A=who2 B=who3 / C=who1 A=who2 B=who3")

-- No gold and nothing earned or spent: in no line, only by name, and it keeps its colour for when it plays again. Gold that is not known counts as none.
local function idle(...) return table.concat(People.of(history(...)).idle, " ") end
same(idle({ "A", 9, 10 }, { "B", 5, 0 }, { "C", 7 }), "B C"); same(idle({ "A", 9, 10 }, { "B", 5, 0, 3, 3 }, { "C", 7, nil, 1 }, { "D", 6, 1 }, { "E", 4, 0, nil, 3 }), "", "it earned, it spent, or it has a copper")
same(look({ "A", 9, 10 }, { "B", 12, 0 }), "B=who1 A=who2 / A=who2"); same(look({ "A", 9, 10 }, { "B", 12, 0, 3, 3 }), "B=who1 A=who2 / A=who2 B=who1", "the same colours when it plays")
same(idle({ "A", 9, 0 }, { "B", 5 }), "", "nobody has any: all of them"); same(#People.of(history({ "A", 9, 0 }, { "B", 5 })).rows, 2)
-- With a bank the others have no gold: the ones that were played last have the colours, not old ones that nobody plays. The time that is shown does not matter.
same(look({ "Bank", 20, 900 }, { "A", 19, 0, nil, nil, 1 }, { "B", 18, 0, nil, nil, 2 }, { "C", 17, 0, nil, nil, 3 }, { "D", 3, 0, 8, 8, 7 }, { "E", 2, 0, 8, 8, 8 }, { "F", 1, 0, 8, 8, 9 }), "Bank=who1 D=who2 E=who3 F=who4 0 autres=others / Bank=who1 F=who4 E=who3 D=who2")
-- Among the others too: they do not count there. One that is left has its own name, none left is no line.
do
    local text, of = look({ "A", 9, 500 }, { "B", 8, 400 }, { "C", 7, 300 }, { "D", 6, 200 }, { "E", 5, 10 }, { "F", 4, 5 }, { "G", 3, 0 }); assert(text:find("D=who4 2 autres=others$"), text); same(#of.shown[5].list, 2); same(of.idle[1], "G"); same(of.where["Player-G"], 5)
    text, of = look({ "A", 9, 500 }, { "B", 8, 400 }, { "C", 7, 300 }, { "D", 6, 200 }, { "E", 5, 10 }, { "F", 4, 0 }, { "G", 3, 0 }); assert(text:find("D=who4 E=others$"), text); same(of.shown[5].list, nil); same(table.concat(of.idle, " "), "F G")
    text, of = look({ "A", 9, 500 }, { "B", 8, 400 }, { "C", 7, 300 }, { "D", 6, 200 }, { "F", 4, 0 }, { "G", 3 }); assert(text:find("/ A=who1 B=who2 C=who3 D=who4$"), text); same(of.shown[5].idle, true)
end

-- A fifth one keeps its name and its session, without a colour, and is last even when it is the oldest
local text, of = look({ "A", 9, 50 }, { "B", 8, 40 }, { "C", 7, 30 }, { "D", 6, 20 }, { "E", 99, 10 })
same(text, "A=who1 B=who2 C=who3 D=who4 E=others / A=who1 B=who2 C=who3 D=who4 E=others"); same(of.shown[5].list, nil); same(of.shown[5].ses.who, "E")

-- From six on the others are one: their gold and reasons together, and who they are, the most gold first. A click on it opens nobody.
text, of = look({ "A", 9, 500, 10, 1 }, { "B", 8, 400 }, { "C", 7, 300 }, { "D", 6, 200 }, { "E", 1, 10, 7, 2 }, { "F", 2, 100, 30, 50 }, { "G", 3, nil, 5, 0 })
same(text, "A=who1 B=who2 C=who3 D=who4 3 autres=others / A=who1 B=who2 C=who3 D=who4 3 autres=others")
local last = of.shown[5]; same(last, of.rows[5]); same(last.close, 110); same(last.open, 125); same(last.earned.loot, 42); same(last.spent.repair, 52); same(last.net, -10); same(last.ses, nil)
same(#last.list, 3); same(last.list[1].name, "F"); same(last.list[2].name, "E"); same(last.list[3].name, "G", "gold that is not known is last"); same(last.list[3].close, nil); same(last.list[1].net, -20); same(of.shown[1].net, 9)
for who, index in pairs({ A = 1, D = 4, E = 5, F = 5, G = 5 }) do same(of.where["Player-" .. who], index) end
-- No gold is more than gold that is not known, also for a newer one
same(select(2, look({ "A", 9, 9 }, { "B", 8, 8 }, { "C", 7, 7 }, { "D", 6, 6 }, { "G", 3, nil, 1 }, { "E", 1, 0, 1, 1 })).shown[5].list[1].name, "E")
-- Nobody of the others has known gold
same(select(2, look({ "A", 9, 5 }, { "B", 8, 4 }, { "C", 7, 3 }, { "D", 6, 2 }, { "E", 1 }, { "F", 2 })).shown[5].close, nil)

-- What is made once stays with its history; another history has its own
local one = history({ "A", 1, 10 }); same(People.of(one), People.of(one)); assert(People.of(one) ~= People.of(history({ "A", 1, 10 })))

-- In a bar: each at its place, the others together, and the bar itself is not changed
local bar = { by = { ["Player-A"] = { earned = { loot = 3 }, spent = {} }, ["Player-E"] = { earned = { loot = 1, quest = 2 }, spent = {} }, ["Player-F"] = { earned = { loot = 5 }, spent = { repair = 4 } }, ["Player-G"] = { earned = {}, spent = { repair = 1 } } } }
local six = history({ "A", 9, 500 }, { "B", 8, 400 }, { "C", 7, 300 }, { "D", 6, 200 }, { "E", 1, 10 }, { "F", 2, 100 }, { "G", 3 })
for _ = 1, 2 do local list = People.inBar(six, bar); same(list[1].earned.loot, 3); same(list[2], nil); same(list[5].earned.loot, 6); same(list[5].earned.quest, 2); same(list[5].spent.repair, 5) end
same(bar.by["Player-E"].earned.loot, 1); same(bar.by["Player-F"].earned.loot, 5); same(next(People.inBar(six, {})), nil)

-- With real sessions: a shorter period changes what they earned, no colour and no order
local now = time()
local function session(who, ago, gold, up) return { rules = 1, guid = "Player-" .. who, who = who, start = now - ago * DAY, stop = now - ago * DAY + HOUR, from = gold - up, to = gold, gold = {}, days = { [tonumber(date("%Y%m%d", now - ago * DAY))] = { earned = { loot = up }, spent = {} } } } end
MurgoldDB.sessions = {}; for i, who in ipairs({ "Ann", "Ben", "Cid", "Dan", "Eve", "Fay" }) do MurgoldDB.sessions[#MurgoldDB.sessions + 1] = session(who, 200 - i, i * 1000, i * 1000); if i % 2 == 0 then MurgoldDB.sessions[#MurgoldDB.sessions + 1] = session(who, i, i * 2000, i * 1000) end end
local all, month = ns.History.read(nil, "year"), ns.History.read(nil, "month"); same(told(People.of(all).shown), told(People.of(month).shown)); same(told(People.of(all).rows), told(People.of(month).rows)); assert(sum(all.earned) > sum(month.earned))
for _, read in ipairs({ all, month }) do
    local open, close, up, down = 0, 0, 0, 0; for _, who in ipairs(People.of(read).shown) do open, close, up, down = open + who.open, close + who.close, up + sum(who.earned), down + sum(who.spent); same(who.open + who.net, who.close, who.name) end
    same(open, read.open); same(close, read.close); same(up, sum(read.earned)); same(down, sum(read.spent))
end

print("ok")
