**English** · [Français](README.fr.md)

![Murgold banner with the mascot, a murloc farmer in a straw hat](.github/readme/banner.png)

Was that last Zul'Farrak run worth it, or did you spend 50 minutes paying for repairs? Murgold records your farms in World of Warcraft: Forever and tells you what they brought in, at auction house prices and at the vendor. It also follows your gold from login to logout, so you can see where it came from and where it went.

This is an early version. Part of it has been tested in the game, the rest only in a simulated client. **The addon is in French only.** The pictures on this page show its text translated into English, but there is no English version to install. The buttons, pages and settings below keep the names the addon shows.

## Install

There is no release yet. To try Murgold, close the game and copy the `Murgold` folder of this repository into `Interface/AddOns`. Launch Forever, then click the murloc on the minimap or type `/murgold`.

Install [Auctionator](https://www.curseforge.com/wow/addons/auctionator) too if you want auction prices. Without it, Murgold only gives the vendor result, and it cannot compare your farms with each other.

## Record a farm

1. Click **Start farm** in the window, Shift+click the minimap button, or type `/murgold rec`. The command also works in a macro.
2. Loot as usual. Murgold notes the items and coin you receive, the enemies you loot, the bosses, the time, the place and your deaths.
3. Click **Stop farm**, or use the same shortcut again.

A panel then shows the gold with auction prices, the gold per hour (from 5 minutes on), what you gathered and what the farm cost in repairs. Repairs are not deducted. Once you have three earlier farms of 5 minutes or more in the same place, it also tells you whether this one was better or worse than usual. **Voir le farm** (view the farm) opens its page.

While you farm, a small bar shows the place, the time and the gold so far. Under the gold is the gold per hour of all your farms since login. The breastplate shows how worn your most worn item is, from green to red. The arrow opens a graph of the gold, and you can drag the bar to move it.

In a dungeon, the bar offers to stop when the final boss is dead or when you leave alive. If Murgold does not know the final boss of a dungeon, it asks after each boss. **Continuer** (continue) keeps the farm going.

## Follow your gold

Sessions need no button. From login to logout, Murgold adds up what your character earns and spends, by reason: quests, coin looted, merchants, auction house, repairs, mail, trainers, flights and trades. What it cannot explain goes to "Autre" (other).

Type `/murgold gold` to see the session in progress. At your next login, one line in the chat gives the result of the last one.

**Toutes ses sessions** (all their sessions) shows one character over 30 days, 3 months, 1 year or everything. **Tous les personnages** (all characters) shows the same for all of them together, and who has the gold.

## Find what pays

- **Tous les farms** (all farms) and **Monde ouvert** (open world) list your farms by date, gold or gold per hour. **Résumé** (summary) tells a farm in order, with what each boss or rare left. **Butin** (loot) shows who gave the gold, then each item and where it sells best.
- In the open world, a map shows your route, where the gold fell and your best finds.
- **Donjons** (dungeons) puts the dungeon with the best gold per hour first. Farms alone and in a group are kept apart, and each wing of Scarlet Monastery has its own line. Below the list, a graph compares the farms of the chosen dungeon: the gold during the last ten, or the gold per hour of each.
- **Ennemis** (enemies) lists every enemy you looted, with its gold and, from 10 corpses on, its gold per corpse.

Click a graph in the panel on the right to enlarge it. In the loot of a farm, click an item with an auction price to count it at the vendor price instead, and click again to undo. The bin deletes a finished farm or session, after asking you to confirm.

## Make it yours

Open **Réglages** (settings) from the window or from **Options → AddOns**. The settings are the same for all your characters.

- Choose a theme: **Murgold**, flat and dark, or **Forever**, like the game's own windows. Then click **Recharger** (reload), out of combat.
- **Afficher le bouton de la minicarte** shows or hides the minimap button. `/murgold` works without it.
- **Proposer un farm à l'entrée d'un donjon** asks whether to start a farm when you enter a dungeon alone, once per visit. It is on by default.
- **Montrer une image sur les plantes et les minerais** shows a picture over the plant or ore near you. It is off by default; the FAQ explains what it does to the game's interact key.

## Screenshots

The addon's text is translated into English for these pictures. The characters, farms and prices are made up.

![All farms, with the summary of a Zul'Farrak farm: gold with auction and vendor prices, gold over time and each boss with what it left](.github/readme/farm.png)

### While you farm, and when you stop

![The farm bar with its gold graph, and the result panel of a finished farm](.github/readme/bar.png)

### Open world

![A Durotar farm with its route on the map, the best finds, and the enemies that gave the gold](.github/readme/open-world.png)

### Sessions

![Sessions page with the gold of the current session over time, and where it comes from](.github/readme/sessions.png)

![All characters together: their gold over time, and what they earned and spent each week](.github/readme/all-characters.png)

### Dungeons

![Dungeons sorted by gold per hour, with the gold during the last ten Zul'Farrak farms and the best finds there](.github/readme/dungeons.png)

### Forever theme

![Enemies page in the Forever theme, with the gold and loot of one enemy](.github/readme/forever-theme.png)

## FAQ

### How is the gold of a farm counted?

Auction prices are taken after the 5% cut. Murgold uses the vendor price when it is higher, or when an item has no known auction price or cannot be sold there. Prices are fixed when you stop, so an old farm keeps its result.

In a group, only your share of the coin counts. Quest rewards, crafted items, purchases and sales do not count.

### What is "usual" for a dungeon?

It is the median gold per hour of your 20 latest farms there that lasted 5 minutes or more, with Auctionator. Farms alone and in a group are never compared with each other, nor are the wings of Scarlet Monastery. One lucky find does not change it much. The detail of a dungeon also gives the average, lucky finds included.

### Does a farm survive a `/reload` or a logout?

Yes, and the time spent offline does not count. After a new login, the bar asks whether to go on with a farm you did not stop. The game saves addon data only at logout or `/reload`, so a crash can lose the farm and the session in progress. A farm without loot is not kept.

### Why is there only one picture over plants and ore?

The game tells addons about one object only, the one its interact key would pick. You see one picture at a time, about 15 yards away at most.

While the setting is on, Murgold turns on the interact key and its icons and lets it search further around you. These values are temporary, and your own settings are never written. Murgold leaves this off with the gamepad interface, or when the sparkles, beams or one-key fishing of Blackthornes_Farmer are on.

## Feedback

Report bugs or suggest improvements in [GitHub Issues](https://github.com/bedhev-spec/Murgold/issues).

## Legal

Murgold is released under the [MIT License](LICENSE). Its fonts keep their own licences, in `Murgold/Media`.

Murgold is an unofficial fan project. It is not affiliated with or endorsed by Blizzard Entertainment. World of Warcraft and Warcraft are trademarks of Blizzard Entertainment, Inc.
