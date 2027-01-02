[English](README.md) · **Français** · [Deutsch](README.de.md)

![Bannière de Murgold avec sa mascotte, un murloc fermier en chapeau de paille](.github/readme/banner.png)

Ton dernier Zul'Farrak valait-il le coup, ou as-tu passé 50 minutes à payer des réparations ? Murgold enregistre tes farms dans World of Warcraft: Forever et te dit ce qu'ils rapportent, aux prix de l'hôtel des ventes et chez le vendeur. Il suit aussi ton or de la connexion à la déconnexion, pour voir d'où il vient et où il part.

C'est une première version, testée dans le jeu. L'addon est en anglais, en français et en allemand : il suit la langue de ton jeu, et s'affiche en anglais dans toutes les autres.

## Installation

Télécharge le ZIP de la dernière version dans les [versions publiées](https://github.com/bedhev-spec/Murgold/releases), ferme le jeu et extrais le dossier `Murgold` dans `Interface/AddOns`. Lance Forever, puis clique sur le murloc de la minicarte ou tape `/murgold`.

Installe aussi un addon de prix si tu veux les prix de l'hôtel des ventes : [Auctionator](https://www.curseforge.com/wow/addons/auctionator), TradeSkillMaster (TSM), [Auctioneer](https://www.curseforge.com/wow/addons/auctioneer-forever) ou [Forever Profiteer](https://www.curseforge.com/wow/addons/forever-profiteer). Sans addon de prix, Murgold compare tes farms aux prix du vendeur. Si tu en installes un plus tard, les farms notés avant restent dans tes listes avec leur or au vendeur, mais ils ne sont pas comparés aux nouveaux.

Un addon de prix peut ne connaître que les prix qu'il a vus : s'il n'en a aucun, scanne l'hôtel des ventes avant de farmer. Un objet sans prix à l'hôtel des ventes compte au prix du vendeur, et un farm garde les prix du moment où tu l'as arrêté.

## Enregistrer un farm

1. Clique sur **Démarrer** dans la fenêtre, fais Maj+clic sur le bouton de la minicarte, ou tape `/murgold rec`. La commande marche aussi dans une macro. Seul dans un donjon, tu n'as rien à faire : le farm démarre automatiquement quand tu entres.
2. Ramasse ton butin comme d'habitude. Murgold note les objets et les pièces que tu reçois, les ennemis dont tu ramasses le butin, les boss, le temps, le lieu, tes buffs, les consommables que tu utilises et tes morts.
3. Clique sur **Stop** dans la barre, ou refais le même raccourci.

Pour faire une pause, clique sur le point rouge de la barre ou tape `/murgold pause` ; refais-le pour reprendre. Rien ne compte pendant une pause. Un farm de donjon ne reprend que dans son donjon, un farm en monde ouvert qu'en monde ouvert. Toi seul mets fin à la pause. Si tu entres seul dans un donjon avec un farm d'un autre endroit, en pause ou non, Murgold propose de l'arrêter et d'enregistrer ce donjon.

Un panneau montre alors l'or aux prix de l'hôtel des ventes (aux prix du vendeur sans addon de prix), l'or par heure (à partir de 5 minutes), ce que tu as récolté et ce que le farm a coûté en réparations. Les réparations ne sont pas déduites. Dès que tu as déjà trois farms de 5 minutes ou plus au même endroit, il dit aussi si celui-ci est meilleur ou moins bon que d'habitude. **Voir le farm** ouvre sa page.

Pendant un farm, une petite barre affiche le lieu, le temps, l'or obtenu jusque-là et, à partir de 5 minutes, l'or par heure de ce farm. Clique sur le nom, ou sur les deux flèches qui le suivent, pour voir ta session à la place : le temps, l'or et l'or par heure de tous tes farms depuis la connexion. Clique encore pour revenir ; survole la barre pour voir les deux montants par heure. Le plastron montre l'état de ta pièce d'équipement la plus usée, du vert au rouge. La flèche ouvre un graphique qui suit la barre : l'or de ce farm, ou l'or par heure de chaque farm de la session, avec une ligne blanche pour la moyenne. Tu peux glisser la barre pour la déplacer.

Le reste du temps, un widget suit ta session : l'or gagné moins l'or dépensé depuis la connexion, et l'or par heure. L'or par heure apparaît après 5 minutes. Il compte les quêtes, les pièces, les ventes au vendeur et à l'hôtel des ventes, temps en ville compris, mais pas le courrier ni les échanges. Clique sur le bouton au point rouge pour commencer un farm : la barre du farm prend sa place jusqu'à la fin. Passe la souris sur le widget pour voir le détail, avec l'or estimé des farms de cette session et du dernier, et glisse-le depuis n'importe quel point pour le déplacer.

Dans un donjon, la barre propose d'arrêter quand le boss final est mort ou quand tu sors vivant ; à la sortie, tu peux aussi le mettre en pause. Si Murgold ne connaît pas le boss final d'un donjon, il demande après chaque boss, et **Continuer** laisse le farm en cours.

Le jeu ne te laisse entrer que dans quelques nouveaux donjons par heure. Murgold les compte et te dit combien il en reste, ou dans combien de minutes environ le prochain est possible : quand tu passes la souris sur le widget, à côté du titre de **Donjons**, et dans le résultat d'un farm de donjon dès qu'il en reste deux ou moins. C'est une estimation, car le jeu ne donne pas ce nombre. Murgold compte 5 donjons par heure pour chaque personnage, tous donjons confondus, et peut t'annoncer une attente un peu plus longue que nécessaire. Pendant la première heure où il suit un personnage, des donjons ont pu lui échapper : il affiche alors 5, moins ceux qu'il a vus, avec un signe d'avertissement. Ensuite, rien ne s'affiche avant le premier donjon de l'heure. Les minutes ont toujours ce signe. Une infobulle, ou une ligne en dessous sur le widget, dit pourquoi.

## Suivre ton or

Les sessions n'ont besoin d'aucun bouton. De la connexion à la déconnexion, Murgold additionne ce que ton personnage gagne et dépense, par raison : quêtes, pièces ramassées, marchands, hôtel des ventes, réparations, courrier, entraîneurs, vols et échanges. Ce qu'il ne peut pas expliquer va dans « Autre ».

Tape `/murgold gold` pour voir la session en cours. À ta prochaine connexion, une ligne dans le chat donne le résultat de la dernière.

**Mon or** montre le personnage que tu joues, aujourd'hui ou sur une plus longue période : ce qu'il avait au départ, ce qu'il a gagné et dépensé, et ce qu'il a maintenant. La page montre aussi d'où vient l'or et où il part, l'or au fil du temps, et sous **Meilleurs farms** le meilleur donjon et le meilleur farm de 15 minutes ou plus dans le monde ouvert. Pour un autre de tes personnages, ouvre une de ses sessions : **Toutes ses sessions** le montre sur les mêmes périodes. **Tous les personnages** les additionne et montre à qui est l'or : tes quatre personnages les plus riches ont chacun leur couleur, dans la liste, les sources et les deux graphiques, et les autres sont regroupés.

Les deux pages listent ce que tu as **vendu à l'HV**, par objet, avec l'or reçu une fois la taxe déduite. Un objet qu'aucun de tes farms n'a donné reçoit son image dès que Murgold l'a vu dans tes sacs à l'ouverture de l'hôtel des ventes ; en attendant, il a un point d'interrogation. Murgold ne dit pas de quel farm vient un objet vendu, car le jeu ne l'indique pas.

## Trouver ce qui rapporte

- **Tous les farms** et **Monde ouvert** listent tes farms par date, par or ou par or par heure. La liste est en sections : la dernière heure, le dernier jour, cette semaine, puis chaque mois. Clique sur une section pour la replier ; ses totaux restent visibles. **Par lieu** fait plutôt une section pour chaque lieu.
- Le champ de recherche au-dessus des listes de farms, de donjons et de sessions trouve un lieu, une date ou un personnage. Tu peux taper plusieurs mots, par exemple `tanaris déc`. Dans les sessions, il trouve aussi les lieux où tu as fait un farm.
- **Résumé** raconte un farm dans l'ordre et nomme le meilleur objet de chaque boss ou rare. Une barre partage son or en deux : les pièces, les objets gris et blancs d'un côté, les objets verts et mieux de l'autre. **Butin** montre qui a rapporté l'or, puis chaque objet et où il se vend le mieux. Si tu as vendu cet objet dans les 30 derniers jours, sa ligne HV dit aussi à quel prix. Sous les montants d'un farm terminé, de petites images montrent les buffs que tu as eus pendant au moins 5 % du farm, les plus longs d'abord, 12 au plus. Les buffs très courts n'y sont pas. Survole une image pour voir pendant quelle part du farm tu l'avais. Le jeu cache tes buffs en combat : un buff qui commence et finit dans le même combat n'y est donc pas. La ligne du dessous montre les consommables que tu as utilisés, comme les potions, la nourriture, les parchemins, les bandages et la dynamite, avec leur nombre et leur valeur à l'hôtel des ventes. C'est seulement pour information : Murgold ne la déduit jamais de ton or, car ceux que tu fabriques te coûtent moins. Quand aucun n'a de prix HV, il y a un tiret. Une fois le farm terminé, survole un consommable qui donne un buff de moins de 30 minutes pour voir combien de temps, au plus, tu as eu ce buff, même en combat.
- **Désenchantement**, le troisième onglet d'un farm, montre pour chaque arme et armure de qualité verte ou mieux son prix à l'hôtel des ventes, celui du vendeur et ce que la désenchanter pourrait rapporter. **Voir les chances** ouvre le détail. Désenchanter est un pari : cela ne compte jamais dans l'or d'un farm. L'onglet n'existe que pour les farms enregistrés avec un addon de prix. Cela marche avec tous les addons de prix : les matériaux ont les prix de l'addon que ce farm utilise. Pour un objet épique, cela commence au niveau d'objet 40. Un épique de niveau d'objet 56 ou plus peut ne pas donner son cristal sur Forever : Murgold montre la valeur, mais ne conseille jamais de le désenchanter. Un point doré sur l'onglet signale qu'au moins un objet pourrait valoir la peine d'être désenchanté ; il cesse de pulser une fois l'onglet ouvert.
- Dans le monde ouvert, une carte montre ton trajet, où l'or est tombé et tes meilleures trouvailles.
- **Donjons** met en premier le donjon qui donne le meilleur or par heure. Les farms seul et en groupe sont comptés à part, et chaque aile du Monastère écarlate a sa ligne. Sous la liste, un graphique compare les farms du donjon choisi : l'or au cours des dix derniers, ou l'or par heure de chacun des 40 derniers, partagé de la même façon. **Masquer** retire le graphique, et la page montre alors deux fois plus de donjons. **Par date** liste plutôt chaque farm fait dans un donjon.
- Sur la page d'un donjon, **Un buff t'a fait gagner du temps ?** compare la durée habituelle de tes derniers farms là-bas avec et sans un buff, dès qu'il y en a 3 avec et 3 sans. Les consommables qui donnent un buff court, comme une potion de 30 secondes, sont comparés aussi : les farms où tu en as utilisé un avec ceux où tu ne l'as pas fait. Ce n'est qu'un indice : ton niveau et ton équipement changent aussi. Les farms enregistrés avant que Murgold ne note les buffs sont laissés de côté.
- **Ennemis** liste tous les ennemis dont tu as ramassé le butin, avec leur or et, à partir de 10 cadavres, l'or par cadavre.

Clique sur un graphique du panneau de droite pour l'agrandir. Dans le butin d'un farm, clique sur un objet qui a un prix à l'hôtel des ventes pour le compter au prix du vendeur, et clique encore pour annuler. La corbeille supprime un farm terminé ou une session terminée, après confirmation.

## À ton goût

Ouvre **Réglages** depuis la fenêtre ou depuis **Options → AddOns**. Les réglages sont les mêmes pour tous tes personnages. Le premier onglet, **Général**, contient ce que Murgold affiche, l'onglet **Farms** ce qu'il fait d'un farm. L'onglet **Nouveautés** liste ce que chaque version a apporté.

- Choisis un thème : **Murgold**, plat et sombre, ou **Forever**, comme les fenêtres du jeu. Clique ensuite sur **Recharger**, hors combat.
- **Afficher le bouton de la minicarte** montre ou cache ce bouton. `/murgold` marche sans lui.
- **Montrer une image sur les plantes et les minerais** affiche une image au-dessus de la plante ou du minerai près de toi. C'est éteint par défaut ; la FAQ explique l'effet sur la touche d'interaction du jeu.
- **Afficher le widget quand aucun farm n'est en cours** montre ou cache le widget de ta session. La barre d'un farm s'affiche toujours. C'est allumé par défaut. **Y afficher l'armure** ajoute l'état de ta pièce d'équipement la plus usée, et **Y afficher la place dans les sacs** ajoute la place qui reste dans tes sacs. Ces deux réglages sont éteints par défaut.

Dans l'onglet **Farms** :

- **En solo, démarrer automatiquement en donjon** commence un farm quand tu entres dans un donjon sans groupe, une fois par visite. Si tu ressors sans aucun butin, ce farm est jeté. C'est allumé par défaut.
- **Proposer un farm à l'entrée d'un donjon** demande s'il faut commencer un farm quand tu entres seul dans un donjon, une fois par visite. Ce réglage n'a d'effet que si le démarrage automatique est éteint. C'est allumé par défaut.
- **En solo, arrêter une fois le boss final looté** termine automatiquement un farm de donjon, seulement quand tu es sans groupe, quelques secondes après la fermeture de la fenêtre de butin du boss final, hors combat. La barre ne demande alors plus rien au boss final. Si d'autres boss sont encore en vie, loote le boss final en dernier. Si tu laisses du butin dessus, le farm continue et Murgold demande quand tu sors du donjon. Le pic Rochenoire, Stratholme et Hache-tripes ont plusieurs parties, chacune avec son boss final : Murgold demande après chaque partie, et le farm s'arrête automatiquement une fois toutes les parties finies. En groupe, Murgold demande au boss final comme d'habitude. S'il ne connaît pas le boss final, il demande toujours après chaque boss. C'est éteint par défaut.
- **Prix de l'HV** choisit l'addon qui donne les prix. **Automatique** prend le premier qui a un prix pour ton butin, dans cet ordre : Auctionator, TSM, Auctioneer, Profiteer. Un addon qui a déjà donné des prix à un farm reste sa source tant qu'il est chargé, sauf si tu en choisis un autre. Un farm ne mélange jamais les prix de deux addons, et un farm terminé garde les siens. Si l'addon que tu as choisi n'est pas chargé, Murgold n'en prend pas un autre : il utilise les prix du vendeur. Cette page te dit quand cet addon manque.
- **Comparer la vente et le désenchantement** ajoute l'onglet Désenchantement à chaque farm qui a des prix de l'hôtel des ventes. C'est allumé par défaut.
- **Noter mes buffs et consommables pendant un farm** note tes buffs pour la page du farm et celle du donjon, et les consommables que tu utilises pour la page du farm. Éteint, Murgold ne note et n'affiche rien de tout cela. C'est allumé par défaut.

## Captures d'écran

Les images montrent l'addon en anglais, dessiné hors du jeu. Les personnages, les farms et les prix sont inventés.

![Mon or : ce que le personnage possède, a gagné et dépensé sur 30 jours, son or au fil du temps, d'où il vient, et les meilleurs farms](.github/readme/my-gold.png)

![Tous les farms, avec le résumé d'un farm à Zul'Farrak : or à l'hôtel des ventes et au vendeur, buffs et consommables utilisés, et or au fil du temps](.github/readme/farm.png)

### Pendant le farm, et à l'arrêt

![La barre de farm avec son graphique de l'or, et le panneau de résultat d'un farm terminé](.github/readme/bar.png)

### Le reste du temps

![Le widget avec l'or depuis la connexion et l'or par heure, et ses détails au survol : ce qui a été gagné et dépensé, les donjons restants cette heure et les farms de cette session](.github/readme/widget.png)

### Vendre ou désenchanter

![L'onglet Désenchantement d'un farm : une carte par objet avec son prix à l'hôtel des ventes, celui du vendeur et ce que le désenchanter pourrait rapporter](.github/readme/disenchanting.png)

### Monde ouvert

![Un farm en Durotar avec son trajet sur la carte, les meilleures trouvailles et les ennemis qui ont donné l'or](.github/readme/open-world.png)

### Sessions

![Page des sessions avec l'or de la session en cours au fil du temps, et d'où il vient](.github/readme/sessions.png)

![Tous les personnages réunis : ce que chacun a gagné et possède maintenant, et d'où vient l'or, avec une couleur par personnage](.github/readme/all-characters.png)

### Donjons

![Donjons triés par or par heure, avec l'or au cours des dix derniers farms à Zul'Farrak et les meilleures trouvailles là-bas](.github/readme/dungeons.png)

### Thème Forever

![Page Mon or dans le thème Murgold et dans le thème Forever, côte à côte](.github/readme/themes.png)

![Page des ennemis dans le thème Forever, avec l'or et le butin d'un ennemi](.github/readme/forever-theme.png)

## FAQ

### Comment l'or d'un farm est-il compté ?

Les prix de l'hôtel des ventes sont pris après la commission de 5 %. Murgold utilise le prix du vendeur quand il est plus haut, ou quand un objet n'a pas de prix connu à l'hôtel des ventes ou ne peut pas y être vendu. Les prix sont fixés à l'arrêt : un ancien farm garde donc son résultat.

En groupe, seule ta part des pièces compte. Les récompenses de quête, les objets fabriqués, les achats et les ventes ne comptent pas.

### Que veut dire « d'habitude » pour un donjon ?

C'est la médiane de l'or par heure de tes 20 derniers farms là-bas de 5 minutes ou plus. Avec un addon de prix, elle utilise les prix de l'hôtel des ventes, et seuls les farms notés avec un addon comptent. Sans addon, elle utilise les prix du vendeur, et tous comptent. Les farms seul et en groupe ne sont jamais comparés entre eux, ni les ailes du Monastère écarlate. Un coup de chance la change peu. Le détail d'un donjon donne aussi la moyenne, coups de chance compris.

### Un farm survit-il à un `/reload` ou à une déconnexion ?

Oui, et le temps hors ligne ne compte pas. Après un `/reload`, le farm continue. Après une reconnexion, il est en pause, et la barre demande s'il faut le garder ou l'arrêter. Dans son donjon, ou dans une zone où il a enregistré, un clic suffit pour le reprendre. La barre demande à nouveau quand tu retournes dans le donjon d'un farm en pause. Le jeu n'enregistre les données des addons qu'à la déconnexion ou au `/reload` : un plantage peut donc faire perdre le farm et la session en cours. Un farm sans butin n'est pas gardé.

### Pourquoi une seule image au-dessus des plantes et des minerais ?

Le jeu ne signale aux addons qu'un seul objet, celui que sa touche d'interaction choisirait. Tu vois une image à la fois, à une quinzaine de mètres au plus.

Tant que le réglage est allumé, Murgold active la touche d'interaction et ses icônes, et la fait chercher plus loin autour de toi. Ces valeurs sont temporaires, et tes propres réglages ne sont jamais écrits. Murgold ne fait rien de tout cela avec l'interface manette, ou quand les étincelles, les faisceaux ou la pêche à une touche de Blackthornes_Farmer sont allumés.

## Retours

Signale un bug ou propose une amélioration dans les [issues GitHub](https://github.com/bedhev-spec/Murgold/issues).

## Mentions légales

Murgold est publié sous [licence MIT](LICENSE). Ses polices gardent leurs propres licences, dans `Murgold/Media`. Les chances de désenchantement viennent du [Warcraft Wiki](https://warcraft.wiki.gg/wiki/Disenchanting_tables) ([CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)), corrigées avec ce que les joueurs ont obtenu sur Forever ([Wowhead](https://www.wowhead.com/forever), décembre 2026). Elles peuvent encore différer par endroits.

Murgold est un projet de fan non officiel. Il n'est ni affilié à Blizzard Entertainment, ni approuvé par lui. World of Warcraft et Warcraft sont des marques de Blizzard Entertainment, Inc.
