-- The change log of the settings: data only, the newest version first.
-- A release adds one entry at the top: its final version, then what is new, improved and fixed, in this order and only what it has. LocaleFr and LocaleDe have the same lines.
local _, ns = ...
local L = ns.L
local NEW, IMPROVED, FIXED = L("New features"), L("Improvements"), L("Fixed")

ns.Changelog = {
    { version = "1.1.1",
        { FIXED,
            L("In German, the gold on the Summary of a farm no longer runs into the gold per hour."),
            L("My gold: “Gold now” and “Result” stay apart, even with six digits each."),
            L("Disenchanting: words and prices no longer overlap when your loot is worth a fortune. If space runs out, amounts from 100 gold are shown without their silver."),
            L("Large graphs: bosses and farms are marked at the right time again, also when you count in hundreds of thousands."),
            L("Large graph of a farm: the name of the last boss no longer covers the “AH” amount. This one was for everybody, rich or not."),
        },
    },
    { version = "1.1.0",
        { NEW,
            L("See the buffs you had during a farm. Hover one to see for how much of the farm you had it."),
            L("See the consumables you used, such as potions, food and scrolls, with what they are worth at the auction house. They are never taken off your gold."),
            L("The page of a dungeon compares your usual time with and without a buff, once you have 3 farms of each. It is only a hint: your level and gear change too."),
            L("One new setting stops Murgold from noting your buffs and consumables."),
            L("A welcome panel, once for each character, tells you which price addon Murgold uses."),
        },
        { IMPROVED,
            L("The Disenchanting tab shows each item in its own card, with the best choice highlighted."),
            L("The pages of farms, dungeons, enemies and sessions are easier to read."),
            L("The scrollbar works like the game's: a click beside the thumb moves one page."),
            L("An item you sold gets its picture even if no farm gave it, once Murgold has seen one in your bags at the auction house."),
        },
    },
    { version = "1.0.0",
        { NEW,
            L("The first release! Murgold records your farms and follows your gold."),
            L("Record a farm from the window, the minimap button or a macro: loot, coin, enemies, bosses, time, place, deaths and repair costs."),
            L("See the gold and the gold per hour at auction prices, or at vendor prices if you have no price addon."),
            L("Compare your dungeons, solo and in a group apart, with a graph of your latest farms."),
            L("In the open world, see your route on the map and where the gold dropped."),
            L("For green and blue gear, see what selling or disenchanting could bring."),
            L("See where your gold comes from and where it goes, and what you sold at the auction house, for one character or all of them."),
            L("In English, French and German, with two themes."),
        },
    },
}
