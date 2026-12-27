**English** · [Français](README.fr.md)

<img src="logo/c.png" alt="Murgold logo: a murloc farmer with a straw hat, a gold coin and golden wheat" width="160">

# Murgold

Murgold records your farms in World of Warcraft: Forever and tells you what they brought in: the gold estimated with auction house prices, and the gold you would get from a vendor. It also follows your character's real gold from login to logout.

This is an early version. Part of it has been tested in the game, the rest only in a simulated client. Its interface is in French only.

## Install

There is no release yet. To try it, close the game and copy the `Murgold` folder of this repository into `Interface/AddOns`.

Auction prices come from [Auctionator](https://www.curseforge.com/wow/addons/auctionator). Without it, Murgold only gives the vendor result.

## Use

### A farm

1. Click **Start farm** in the window, Shift+click the minimap button, or type `/murgold rec`. You can put it in a macro.
2. Loot as usual. Murgold notes the items and coin you receive, the enemies you loot, the bosses, the time and the place. It also saves your level at the start and how often you died.
3. Click **Stop farm** in the window or on the bar, Shift+click the minimap button again, or type `/murgold rec` again, to stop. A panel shows the result where the bar was: the gold with auction prices, the gold per hour (from 5 minutes), how it compares with your usual farm there, what you gathered, and the repairs the farm caused (not deducted). **Voir le farm** opens its page. The panel stays until you close it, press Escape, open the window, start another farm or are asked at the entrance of a dungeon; chat only keeps one line.

A farm goes on after a `/reload` or a new login, and the time spent offline does not count. A farm without loot is not kept. The game saves addon data only at logout or `/reload`, so a crash loses the farm and the gold session in progress.

While you farm, a small bar shows the place, the time and the gold so far with auction prices. Below, the gold per hour of all your farms since login: their gold divided by the time spent in them, from 5 minutes on, with Auctionator. A farm resumed from an earlier session counts whole. A small breastplate shows how worn your most worn item is: green from 70 %, orange from 40 %, dark orange from 20 %, then red. Drag the bar to move it. Its arrow opens a small graph of the gold of the farm. In a dungeon, it also offers to stop:

- when the final boss is dead, or after each boss in a dungeon whose final boss Murgold does not know yet. Other bosses may still be alive: **Continuer** keeps the farm going.
- when you leave the dungeon alive. A corpse run does not count.

After a new login, it also asks whether to go on with a farm that was not stopped. **Continuer** closes the question and the farm goes on.

When you enter a dungeon alone and no farm is in progress, a small panel asks whether to start one. It asks once for each visit, and never after a login or a `/reload` inside. Drag it to move it. It does not ask with the gamepad interface. To turn it off, clear **Proposer un farm à l'entrée d'un donjon** in **Réglages**.

### The gold of a session

This needs no button. From login to logout, Murgold adds up what your character earned and spent, by reason: quests, coin looted, merchants, auction house, repairs, mail, trainers, flights and trades. What it cannot explain goes to "Autre".

- `/murgold gold` shows the session in progress.
- At your next login, one line gives the result of the last session.

A `/reload` does not end a session. Each character has its own.

### A picture over plants and ore

Check **Montrer une image sur les plantes et les minerais** in **Réglages** to see a medallion over the plant or the ore near you. It is off by default. The game tells addons about one object only, the one its interact key would pick: so there is one picture at a time, about 15 yards away at most, and it is no radar.

While it is on, Murgold turns on the game's interact key and its icons, and lets it search further, all around you. These are temporary values: your own settings are never written. They wait for the end of a fight, and give way while you fish or channel a spell, for the addons that help with fishing. With the gamepad interface, or when the sparkles, beams or one-key fishing of Blackthornes_Farmer are on, Murgold does nothing.

### The window

`/murgold` or the button on the minimap opens it. The page in **Options → AddOns** opens it on **Réglages**. Drag its title, or the minimap button, to move it.

- **Sessions**: what each session earned and spent, its result, its gold over time and by reason, its farms, and the sessions before it: click one to open it. **Toutes ses sessions** shows the gold of this character over 30 days, 3 months, 1 year or everything: the gold owned, and what was earned and spent per day, week or month. The button **Tous les personnages**, over the list, shows the same for all your characters together, and who has the gold. **Revenir à la session** or a click on a session goes back.
- **Sessions** and **Donjons** have a search over the list, for a character or a dungeon: any part of the name, without capitals or accents. The cross empties it, Escape leaves the field.
- **Tous les farms**, **Monde ouvert**: your farms, sorted by date, gold or gold per hour; a second click on a column turns the list round. A farm shows its gold with auction and vendor prices, and its gold over time. With a boss or a rare, **Résumé** tells it in order: each boss or rare with what it left, and the other large finds. Otherwise it shows your best finds. At the bottom, your farms in the same place. **Butin** shows who gave the gold, then each item and where it sells best. In these lists, a gold dragon marks a boss, a silver one a rare; a rare is recognised when its corpse is your target, or under the mouse, as you open it. **Récolte et coffres** holds plants, ore, fish, hides and chests, with their total. In the open world a map shows your route, where the gold fell and the best finds, and the time spent in each zone when there are several. From the fourth farm in the same place, it also shows the usual gold per hour there, from the 20 latest farms before it. Farms alone and in a group are kept apart.
- **Donjons**: one line for each dungeon you farmed, the best gold per hour first, so you see which one is worth it. Alone and in a group are two lines. Each wing of Scarlet Monastery has its own, named after its last boss. The amounts are the usual ones of your 20 latest farms there that lasted 5 minutes or more, with Auctionator. The detail also shows the average, lucky finds included, a graph with one bar per counted farm, once there are three, the best finds, who brings in the gold, and the latest farms: click one to open it. The small dungeon button on a farm goes the other way.
- **Ennemis**: every enemy you looted in all your farms, with its gold, the number of corpses and the gold per corpse (from 10 corpses). Its detail shows where you looted it and what it gave, its hide included. A click on an enemy of a farm opens it here.
- In the loot of a farm, click an item that has an auction price to count it at the vendor price in this farm. Click again to undo.
- Two themes: **Murgold**, flat and dark, the default one, and **Forever**, like the game. Choose one in **Réglages**, then click **Recharger** there, out of combat.
- Click a graph to enlarge it, and move the mouse over it for the exact values.
- **Réglages** can also hide the minimap button (clear **Afficher le bouton de la minicarte**), and shows the version of Murgold and its commands.
- The bin deletes a finished farm or session, after asking you to confirm.

## How the gold of a farm is counted

- Auction prices are taken after the 5% cut. The vendor price is used when it is higher, or when the item cannot be sold at the auction house or has no known price.
- Prices are fixed when you stop, so an old farm keeps its result.
- In a group, only your share of the coin counts.
- Quest rewards, crafted items, purchases and sales do not count.

## Feedback

Report bugs or suggest improvements in [GitHub Issues](https://github.com/bedhev-spec/Murgold/issues).

## Legal

Murgold is an unofficial fan project. It is not affiliated with or endorsed by Blizzard Entertainment. World of Warcraft and Warcraft are trademarks of Blizzard Entertainment, Inc.
