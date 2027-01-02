**English** · [Français](README.fr.md) · [Deutsch](README.de.md)

![Murgold banner with the mascot, a murloc farmer in a straw hat](.github/readme/banner.png)

Was that last Zul'Farrak run worth it, or did you spend 50 minutes paying for repairs? Murgold records your farms in World of Warcraft: Forever and tells you what they brought in, at auction house prices and at the vendor. It also follows your gold from login to logout, so you can see where it came from and where it went.

This is an early version, tested in the game. The addon is in English, French and German: it follows the language of your game, and any other language gets English.

## Install

Download the ZIP of the latest version from the [releases](https://github.com/bedhev-spec/Murgold/releases), close the game and extract the `Murgold` folder into `Interface/AddOns`. Launch Forever, then click the murloc on the minimap or type `/murgold`.

Install a price addon too if you want auction prices: [Auctionator](https://www.curseforge.com/wow/addons/auctionator), TradeSkillMaster (TSM), [Auctioneer](https://www.curseforge.com/wow/addons/auctioneer-forever) or [Forever Profiteer](https://www.curseforge.com/wow/addons/forever-profiteer). Without one, Murgold compares your farms at vendor prices. If you install one later, the farms you recorded before stay in your lists with their vendor gold, but they are not compared with the new ones.

A price addon may only know the prices it has seen: if it has none, scan the auction house before you farm. An item without an auction price counts at its vendor price, and a farm keeps the prices it had when you stopped it.

## Record a farm

1. Click **Start farm** in the window, Shift+click the minimap button, or type `/murgold rec`. The command also works in a macro. Alone in a dungeon, you do not have to: the farm starts by itself when you enter.
2. Loot as usual. Murgold notes the items and coin you receive, the enemies you loot, the bosses, the time, the place, your buffs, the consumables you use and your deaths.
3. Click **Stop** on the bar, or use the same shortcut again.

To take a break, click the red dot of the bar or type `/murgold pause`; do it again to go on. Nothing counts during a pause. A dungeon farm only goes on in its dungeon, an open-world farm only in the open world. Only you end a pause. If you enter a dungeon alone with a farm from another place, paused or not, Murgold offers to stop it and record that dungeon.

A panel then shows the gold with auction prices (at vendor prices without a price addon), the gold per hour (from 5 minutes on), what you gathered and what the farm cost in repairs. Repairs are not deducted. Once you have three earlier farms of 5 minutes or more in the same place, it also tells you whether this one was better or worse than usual. **View farm** opens its page.

While you farm, a small bar shows the place, the time, the gold so far and, from 5 minutes on, the gold per hour of this farm. Click the name, or the two arrows after it, to see your session instead: the time, the gold and the gold per hour of all your farms since login. Click again to go back; hover the bar to see both amounts per hour. The breastplate shows the condition of your most worn item, from green to red. The arrow opens a graph that follows the bar: the gold of this farm, or the gold per hour of each farm of the session, with a white line for the average. You can drag the bar to move it.

The rest of the time, a widget follows your session: the gold earned minus the gold spent since login, and the gold per hour. The gold per hour starts after 5 minutes. It counts quests, coin, vendor and AH sales, time in town included, but not mail or trades. Click the button with the red dot to start a farm: the farm bar takes its place until the end. Hover the widget for the details, with the estimated gold of the farms of this session and of the latest one, and drag it from any point to move it.

In a dungeon, the bar offers to stop when the final boss is dead or when you leave alive; on leaving you can also pause it. If Murgold does not know the final boss of a dungeon, it asks after each boss, and **Continue** keeps the farm going.

The game only lets you into a few new dungeons an hour. Murgold counts them and tells you how many are left, or in about how many minutes the next one is possible: when you hover the widget, beside the title of **Dungeons**, and in the result of a dungeon farm once two or fewer are left. This is an estimate, because the game does not give the number. Murgold counts 5 an hour for each character, all dungeons together, and may tell you to wait a little longer than you have to. In the first hour it follows a character, it may have missed some dungeons: it then shows 5, less the ones it saw, with a warning sign. After that, nothing shows before the first dungeon of the hour. The minutes always have that sign. A tooltip, or a line below on the widget, says why.

## Follow your gold

Sessions need no button. From login to logout, Murgold adds up what your character earns and spends, by reason: quests, coin looted, merchants, auction house, repairs, mail, trainers, flights and trades. What it cannot explain goes to "Other".

Type `/murgold gold` to see the session in progress. At your next login, one line in the chat gives the result of the last one.

**My gold** shows the character you play, today or over a longer time: what it had at the start, what it earned and spent, and what it has now. It also shows where the gold comes from and where it goes, the gold over time, and under **Best farms** the best dungeon and the best single farm of 15 minutes or more in the open world. For another one of your characters, open one of its sessions: **All sessions** shows it over the same periods. **All characters** adds them up and shows whose gold it is: your four richest characters have a color each, in the list, the sources and both graphs, and any others are grouped.

Both pages list what you **sold at the auction house**, by item, with the gold you got after the cut. An item that no farm of yours gave gets its picture once Murgold has seen it in your bags as you open the auction house; until then it has a question mark. Murgold does not say which farm a sold item came from, because the game does not tell.

## Find what pays

- **All farms** and **Open world** list your farms by date, gold or gold per hour. The list is in sections: the last hour, the last day, this week, then each month. Click a section to fold it; its totals stay in view. **By place** makes a section for each place instead.
- The search field over the lists of farms, dungeons and sessions finds a place, a date or a character. You can type several words, such as `tanaris dec`. In the sessions, it also finds the places you farmed.
- **Summary** tells a farm in order and names the best item of each boss or rare. A bar splits its gold in two: coins, gray and white items on one side, items that are green or better on the other. **Loot** shows where the gold came from, then each item and where it sells best. If you sold that item in the last 30 days, its AH line also tells for how much. Under the amounts of a finished farm, small pictures show the buffs you had for at least 5% of it, the longest first, at most 12. Very short buffs are left out. Hover one to see for how much of the farm you had it. The game hides your buffs in a fight, so one that starts and ends in the same fight is not there. The row below shows the consumables you used, such as potions, food, scrolls, bandages and dynamite, with their number and what they are worth at the auction house. This is only for information: Murgold never takes it off your gold, as the ones you craft cost you less. When none of them has an AH price, it shows a dash. Once the farm is over, hover a consumable that gives a buff of less than 30 minutes to see for how long, at most, you had that buff, also in a fight.
- **Disenchanting**, the third tab of a farm, shows for each weapon and armor that is green or better its auction price, its vendor price and what disenchanting it could bring. **See the chances** opens the details. Disenchanting is a bet, so it never counts in the gold of a farm. The tab is there only for farms recorded with a price addon. It works with every price addon: the materials have the prices of the addon that this farm uses. For an epic it starts at item level 40. An epic of item level 56 or more may not give its crystal on Forever, so Murgold shows the value but never recommends it. A golden dot on the tab says that at least one item could be worth disenchanting; it stops pulsing once you have opened the tab.
- In the open world, a map shows your route, where the gold fell and your best finds.
- **Dungeons** puts the dungeon with the best gold per hour first. Farms alone and in a group are kept apart, and each wing of Scarlet Monastery has its own line. Below the list, a graph compares the farms of the chosen dungeon: the gold during the last ten, or the gold per hour of each of the last 40, split in the same two parts. **Hide** puts the graph away, and twice as many dungeons fit on the page. **By date** lists each farm in a dungeon instead.
- On the page of a dungeon, **Did a buff make you faster?** compares the usual time of your latest farms there with and without a buff, once there are 3 with it and 3 without. Consumables that give a short buff, such as a 30-second potion, are compared too: farms where you used one against farms where you did not. It is only a hint: your level and gear change too. Farms recorded before Murgold noted buffs are left out.
- **Enemies** lists every enemy you looted, with its gold and, from 10 corpses on, its gold per corpse.

Click a graph in the panel on the right to enlarge it. In the loot of a farm, click an item with an auction price to count it at the vendor price instead, and click again to undo. The bin deletes a finished farm or session, after asking you to confirm.

## Make it yours

Open **Settings** from the window or from **Options → AddOns**. The settings are the same for all your characters. The first tab, **General**, holds what Murgold shows, the **Farms** tab what it does with a farm. The **Change log** tab lists what each version brought.

- Choose a theme: **Murgold**, flat and dark, or **Forever**, like the game's own windows. Then click **Reload**, out of combat.
- **Show the minimap button** shows or hides the minimap button. `/murgold` works without it.
- **Show a picture over herbs and ore** shows a picture over the herb or ore near you. It is off by default; the FAQ explains what it does to the game's interact key.
- **Show the widget when no farm is recorded** shows or hides the widget of your session. The bar of a farm always shows. It is on by default. **Show the armor on it** adds the condition of your most worn item, and **Show the free bag slots on it** adds the room left in your bags. These two are off by default.

In the **Farms** tab:

- **Start a dungeon farm automatically when solo** starts a farm when you enter a dungeon without a group, once per visit. If you leave without any loot, that farm is thrown away. It is on by default.
- **Offer to start a farm at a dungeon entrance** asks whether to start a farm when you enter a dungeon alone, once per visit. It only has an effect while the automatic start is off. It is on by default.
- **When solo, stop once the final boss is looted** ends a dungeon farm by itself, only while you are in no group, a few seconds after you close the loot window of the final boss, out of combat. The bar then no longer asks at the final boss. If other bosses are still alive, loot the final one last. If you leave loot on it, the farm goes on and Murgold asks when you leave the dungeon. Blackrock Spire, Stratholme and Dire Maul have several sides, each with its own final boss: Murgold asks after each side, and the farm stops by itself once all of them are done. In a group, Murgold asks at the final boss as usual. If it does not know the final boss, it still asks after each boss. It is off by default.
- **Auction prices** chooses the addon that tells the prices. **Automatic** takes the first one that has a price for your loot, in this order: Auctionator, TSM, Auctioneer, Profiteer. An addon that already gave prices to a farm stays its source while it is loaded, unless you choose another one. A farm never mixes the prices of two addons, and a finished farm keeps its own. If the addon you chose is not loaded, Murgold does not take another one: it uses vendor prices. This page tells you when that addon is missing.
- **Compare selling and disenchanting** adds the Disenchanting tab to each farm that has auction prices. It is on by default.
- **Note my buffs and consumables during a farm** notes your buffs for the page of the farm and the page of the dungeon, and the consumables you use for the page of the farm. Off, Murgold notes none and shows none. It is on by default.

## Screenshots

The pictures show the addon in English, drawn outside the game. The characters, farms and prices are made up.

![My gold: what the character has, earned and spent over 30 days, its gold over time, where it comes from, and the best farms](.github/readme/my-gold.png)

![All farms, with the summary of a Zul'Farrak farm: gold with auction and vendor prices, the buffs and the consumables used, and gold over time](.github/readme/farm.png)

### While you farm, and when you stop

![The farm bar with its gold graph, and the result panel of a finished farm](.github/readme/bar.png)

### The rest of the time

![The widget with the gold since login and the gold per hour, and its details under the mouse: what was earned and spent, the dungeons left this hour and the farms of this session](.github/readme/widget.png)

### Sell or disenchant

![The Disenchanting tab of a farm: a card for each item with its auction price, its vendor price and what disenchanting could give](.github/readme/disenchanting.png)

### Open world

![A Durotar farm with its route on the map, the best finds, and the enemies that gave the gold](.github/readme/open-world.png)

### Sessions

![Sessions page with the gold of the current session over time, and where it comes from](.github/readme/sessions.png)

![All characters together: what each one made and has now, and where the gold comes from, in a color for each character](.github/readme/all-characters.png)

### Dungeons

![Dungeons sorted by gold per hour, with the gold during the last ten Zul'Farrak farms and the best finds there](.github/readme/dungeons.png)

### Forever theme

![My gold page in the Murgold theme and in the Forever theme, side by side](.github/readme/themes.png)

![Enemies page in the Forever theme, with the gold and loot of one enemy](.github/readme/forever-theme.png)

## FAQ

### How is the gold of a farm counted?

Auction prices are taken after the 5% cut. Murgold uses the vendor price when it is higher, or when an item has no known auction price or cannot be sold there. Prices are fixed when you stop, so an old farm keeps its result.

In a group, only your share of the coin counts. Quest rewards, crafted items, purchases and sales do not count.

### What is "usual" for a dungeon?

It is the median gold per hour of your 20 latest farms there that lasted 5 minutes or more. With a price addon, it uses auction prices, and only farms recorded with one count. Without one, it uses vendor prices, and all of them count. Farms alone and in a group are never compared with each other, nor are the wings of Scarlet Monastery. One lucky find does not change it much. The detail of a dungeon also gives the average, lucky finds included.

### Does a farm survive a `/reload` or a logout?

Yes, and the time spent offline does not count. After a `/reload` the farm goes on. After a new login it is paused, and the bar asks whether to keep it or stop it. In its dungeon, or in a zone where it recorded, one click resumes it. The bar asks again when you return to the dungeon of a paused farm. The game saves addon data only at logout or `/reload`, so a crash can lose the farm and the session in progress. A farm without loot is not kept.

### Why is there only one picture over herbs and ore?

The game tells addons about one object only, the one its interact key would pick. You see one picture at a time, about 15 yards away at most.

While the setting is on, Murgold turns on the interact key and its icons and lets it search further around you. These values are temporary, and your own settings are never written. Murgold leaves this off with the gamepad interface, or when the sparkles, beams or one-key fishing of Blackthornes_Farmer are on.

## Feedback

Report bugs or suggest improvements in [GitHub Issues](https://github.com/bedhev-spec/Murgold/issues).

## Legal

Murgold is released under the [MIT License](LICENSE). Its fonts keep their own licences, in `Murgold/Media`. The disenchanting chances come from the [Warcraft Wiki](https://warcraft.wiki.gg/wiki/Disenchanting_tables) ([CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)), corrected with what players got on Forever ([Wowhead](https://www.wowhead.com/forever), December 2026). They may still differ in places.

Murgold is an unofficial fan project. It is not affiliated with or endorsed by Blizzard Entertainment. World of Warcraft and Warcraft are trademarks of Blizzard Entertainment, Inc.
