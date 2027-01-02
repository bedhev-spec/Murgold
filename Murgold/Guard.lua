-- What the game calls goes through guard, and a part that may fail alone through try: an error is told to the game once, and 20 different ones at most.
-- The game adds up the errors of all addons, also the same one again and while they are hidden. At 1,000 it offers to turn all addons off.
local _, ns = ...
local told, count = {}, 0

-- In place of the game's CallErrorHandler, with the same three calls: the report shows the function that failed, not this one.
local function tell(why)
    local text = ns.Read.plain(why) or "hidden"
    if told[text] or count == 20 then return why end
    told[text], count = true, count + 1
    SetErrorCallstackHeight(GetCallstackHeight() - 1)
    geterrorhandler()(why)
    SetErrorCallstackHeight(nil)
    return why
end
-- Returns false and the error, or true and what fn returns. For values of our own, see guard.
function ns.try(fn, ...) return xpcall(fn, tell, ...) end

-- For a script, a timer, a hook or a command. What the game gives may be hidden, and nothing says that xpcall takes such a value: it is given from here, up to eight of them.
local fn, a, b, c, d, e, f, g, h -- read again at once: one place is enough for all, also for a call within a call
local function run() fn(a, b, c, d, e, f, g, h) end
function ns.guard(act)
    assert(act) -- now, not at each call
    return function(...)
        fn, a, b, c, d, e, f, g, h = act, ...
        xpcall(run, tell)
    end
end
