-- The gold per hour of the session on the farm bar. Run from the repository root: python tests/run_tests.py
-- A simulated client: a pass does not prove in-game behavior.
local T = dofile("tests/window_support.lua")
local C, same, has, tooltip, world = T.C, T.same, T.has, T.tooltip, T.world
local ns
local function login(real) T.load(real); ns = T.ns(); C.wait(1) end
local function toggle() C.wait(5); SlashCmdList.MURGOLD("rec"); C.wait(1) end
local function loot(copper) local run = ns.Recorder.current(); ns.Run.add(run, 1, ns.Run.source(run, 8127), 0, copper); C.wait(1) end
-- The farm lasts exactly this long, and is still in progress.
local function last(seconds) local _, now = ns.Recorder.current(); assert(seconds > now); C.wait(seconds - now) end
local function says(farms, rate) assert(has("Session, " .. farms), "not " .. farms); assert(has(rate), "not " .. rate) end

-- Farms of before the login never count
login(true); MurgoldDB.runs = { T.farm(1, "Tanaris", "world", 5, 1800), T.farm(2, "Uldaman", "dungeon", 3, 1800) }

-- The first farm: no average before 5 minutes, then the one of this farm
local function about() C.move(1, 1); local box = T.at("Session, 1 farm"); C.move(box[1] + 3, box[2] + 3); return tooltip() end
local ABOUT = "Or par heure de ta session |   | Moyenne de tes farms depuis la connexion, aux prix HV.\nLe temps entre deux farms ne compte pas."
toggle(); says("1 farm", "— / h"); same(about(), ABOUT .. " |   | Moins de 5 minutes : trop peu pour une moyenne."); loot(30000); last(299); says("1 farm", "— / h"); last(300); says("1 farm", "env. 36g 00s / h"); same(tooltip(), ABOUT, "nothing to explain any more, with the mouse still there"); C.move(1, 1); last(500); says("1 farm", "env. 21g 60s / h"); assert(not has("Session, 1 farms")); last(595) -- 600 once stopped

-- The second one: both together, without the time between them; the line on top is only about this farm
toggle(); C.wait(5000); toggle(); assert(has("Session, 2 farms") and has("0c")); last(10); loot(60000); last(600); says("2 farms", "env. 27g 00s / h"); assert(has("10:00") and has("6g 00s"))
-- A price that changes in a finished farm counts at the next look
local done = MurgoldDB.runs[#MurgoldDB.runs]; same(done.seconds, 600); done.items[1] = { link = T.link(10, "Bâton"), vendor = 100, ah = 63158 }; done.ev[3], done.ev[4] = 1, 1; ns.Run.changed(done); C.wait(0); C.wait(1); last(610); says("2 farms", "env. 35g 70s / h")

-- A farm of another character that ends meanwhile, for example from another window of the game, is left out
local other = T.farm(9, "Uldaman", "dungeon", 0, 600); other.guid, other.stop = "Player-2", time(); MurgoldDB.runs[#MurgoldDB.runs + 1] = other; C.wait(10); assert(has("Session, 2 farms")); table.remove(MurgoldDB.runs)

-- A farm without auction prices is left out: its vendor gold would pull the average down. No Auctionator now: both count, at vendor prices, and the tooltip says so
done.noAH = true; C.wait(1); last(630); says("1 farm", "env. 34g 28s / h")
local shop = Auctionator; Auctionator = nil; C.wait(1); assert(has("Session, 2 farms"), "at once, not at the next ten seconds"); C.wait(9); says("2 farms", "env. " .. C.plain(ns.Prices.money((100 + 60000) / (600 + 640) * 3600)) .. " / h"); local line = T.at("Session, 2 farms"); C.move(line[1] + 3, line[2] + 3); same(tooltip(), (ABOUT:gsub("aux prix HV", "aux prix vendeur"))); done.noAH = nil
Auctionator = shop; C.wait(10); says("2 farms", "env. 34g .*"); same(tooltip(), ABOUT, "with the mouse still there"); C.move(1, 1); C.wait(10); assert(has("Session, 2 farms") and not GameTooltip.shown, "no tooltip comes back")

-- It stops at the first farm of before the login
local asked, totals = 0, ns.Run.totals; ns.Run.totals = function(run) asked = asked + 1; assert(run ~= MurgoldDB.runs[1] and run ~= MurgoldDB.runs[2]); return totals(run) end; C.wait(10); assert(asked > 0); ns.Run.totals = totals
local old = MurgoldDB.runs[1]; local ended = old.stop; old.stop = time(); C.wait(10); assert(has("Session, 2 farms"), "the ones before it are not looked at"); old.stop = ended

-- A /reload goes on with the session
C.fire("PLAYER_LOGOUT"); login(false); assert(has("Session, 2 farms"))
-- A new login starts again; the farm in progress counts as a whole
C.fire("PLAYER_LOGOUT"); C.now = C.now + 4000; login(true); last(700); says("1 farm", "env. 30g 85s / h")
-- It ends in this session: it still counts, with all its time: 6g in 705 seconds, and 300 more without gold
toggle(); toggle(); last(300); says("2 farms", "env. 21g 49s / h")
-- A farm without loot is not kept, so it counts no more
toggle(); toggle(); assert(has("Session, 2 farms"))

-- Calm: the same for 10 seconds of farm, also after a loot, while the gold and the time on top follow at once
local function rate() for _, text in ipairs(C.texts()) do if text:find("^env%. .* / h$") then return text end end end
last(20); local was = rate(); assert(was); loot(70000); assert(has("7g 00s") and has("00:21")); same(rate(), was); last(29); same(rate(), was); last(30); assert(rate() ~= was)
-- The next farm does not wait for it
last(35); toggle(); toggle(); assert(has("Session, 3 farms")); loot(100); toggle(); toggle(); assert(has("Session, 4 farms"), "also after one of less than 10 seconds")

-- Before the session is known: the farm in progress alone
ns.Purse.current = function() end; C.wait(10); assert(has("Session, 1 farm"))
-- It fails: the bar and its Stop are there all the same
toggle(); ns.Sessions.farming = function() error("broken") end; C.wait(5); pcall(SlashCmdList.MURGOLD, "rec"); assert(not pcall(C.wait, 1)); assert(has("Stop farm")); pcall(C.press, "Stop farm"); same(ns.Recorder.current(), nil)
-- And the line is back as soon as it works again
C.wait(5); pcall(SlashCmdList.MURGOLD, "rec"); pcall(C.wait, 1); ns.Recorder.current().offer = "Fini ?"; pcall(C.wait, 1); assert(has("Fini %?") and has("Continuer"), "the offer comes all the same"); ns.Sessions.farming = function() return 7, 0, 0 end; C.wait(1); assert(has("Session, 7 farms"))

print("ok")
