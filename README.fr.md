[English](README.md) · **Français**

<img src="logo/c.png" alt="Logo de Murgold : un murloc fermier avec un chapeau de paille, une pièce d'or et du blé doré" width="160">

# Murgold

Murgold enregistre tes farms dans World of Warcraft: Forever et te dit ce qu'ils rapportent : l'or estimé avec les prix de l'hôtel des ventes, et l'or obtenu chez un vendeur. Il suit aussi l'or réel de ton personnage, de la connexion à la déconnexion.

C'est une première version. Une partie a été testée dans le jeu, le reste seulement dans un client simulé. Son interface est uniquement en français.

## Installation

Il n'y a pas encore de version publiée. Pour l'essayer, ferme le jeu et copie le dossier `Murgold` de ce dépôt dans `Interface/AddOns`.

Les prix de l'hôtel des ventes viennent d'[Auctionator](https://www.curseforge.com/wow/addons/auctionator). Sans lui, Murgold donne seulement le résultat au vendeur.

## Utilisation

### Un farm

1. Clique **Start farm** dans la fenêtre, fais Maj+clic sur le bouton de la minicarte, ou tape `/murgold rec`. Tu peux le mettre dans une macro.
2. Ramasse ton butin comme d'habitude. Murgold note les objets et les pièces que tu reçois, les ennemis dont tu ramasses le butin, les boss, le temps et le lieu. Il garde aussi ton niveau au départ et ton nombre de morts.
3. Clique **Stop farm** dans la fenêtre ou sur la barre, refais Maj+clic sur le bouton de la minicarte, ou tape encore `/murgold rec`, pour arrêter. Un panneau montre le résultat à la place de la barre : l'or avec les prix de l'hôtel des ventes, l'or par heure (à partir de 5 minutes), la comparaison avec ton farm habituel à cet endroit, ce que tu as récolté et les réparations causées par le farm (non déduites). **Voir le farm** ouvre sa page. Le panneau reste jusqu'à ce que tu le fermes, appuies sur Échap, ouvres la fenêtre, commences un autre farm ou reçoives la question à l'entrée d'un donjon ; le chat ne garde qu'une ligne.

Un farm continue après un `/reload` ou une reconnexion, et le temps hors ligne ne compte pas. Un farm sans butin n'est pas gardé. Le jeu n'enregistre les données des addons qu'à la déconnexion ou au `/reload` : un plantage fait donc perdre le farm et la session d'or en cours.

Pendant un farm, une petite barre affiche le lieu, le temps et l'or obtenu jusque-là avec les prix de l'hôtel des ventes. En dessous, l'or par heure de tous tes farms depuis la connexion : leur or divisé par le temps passé dedans, à partir de 5 minutes, avec Auctionator. Un farm repris d'une session d'avant compte en entier. Un petit plastron montre l'état de ta pièce d'équipement la plus usée : vert à partir de 70 %, orange à partir de 40 %, orange foncé à partir de 20 %, puis rouge. Glisse la barre pour la déplacer. Sa flèche ouvre un petit graphique de l'or du farm. Dans un donjon, elle propose aussi d'arrêter :

- quand le boss final est mort, ou après chaque boss dans un donjon dont Murgold ne connaît pas encore le boss final. D'autres boss peuvent être encore en vie : **Continuer** laisse le farm en cours.
- quand tu sors du donjon vivant. Une course au cadavre ne compte pas.

Après une reconnexion, elle demande aussi s'il faut continuer un farm qui n'a pas été arrêté. **Continuer** ferme la question et le farm continue.

Quand tu entres seul dans un donjon sans farm en cours, un petit panneau propose d'en commencer un. Il le demande une fois par visite, et jamais après une connexion ou un `/reload` à l'intérieur. Glisse-le pour le déplacer. Il ne demande rien avec l'interface manette. Pour ne plus le voir, décoche **Proposer un farm à l'entrée d'un donjon** dans **Réglages**.

### L'or d'une session

Aucun bouton n'est nécessaire. De la connexion à la déconnexion, Murgold additionne ce que ton personnage gagne et dépense, par raison : quêtes, pièces ramassées, marchands, hôtel des ventes, réparations, courrier, entraîneurs, vols et échanges. Ce qu'il ne peut pas expliquer va dans « Autre ».

- `/murgold gold` affiche la session en cours.
- À ta prochaine connexion, une ligne donne le résultat de la dernière session.

Un `/reload` ne termine pas une session. Chaque personnage a la sienne.

### Une image au-dessus des plantes et des minerais

Coche **Montrer une image sur les plantes et les minerais** dans **Réglages** pour voir un médaillon au-dessus de la plante ou du minerai près de toi. C'est éteint par défaut. Le jeu ne signale aux addons qu'un seul objet, celui que sa touche d'interaction choisirait : il y a donc une seule image à la fois, à une quinzaine de mètres au plus, et ce n'est pas un radar.

Tant que c'est allumé, Murgold active la touche d'interaction du jeu et ses icônes, et la fait chercher plus loin, tout autour de toi. Ce sont des valeurs temporaires : tes propres réglages ne sont jamais écrits. Elles attendent la fin d'un combat, et s'effacent pendant que tu pêches ou canalises un sort, pour les addons qui aident à pêcher. Avec l'interface manette, ou quand les étincelles, les faisceaux ou la pêche à une touche de Blackthornes_Farmer sont allumés, Murgold ne fait rien.

### La fenêtre

`/murgold` ou le bouton de la minicarte l'ouvre. La page dans **Options → AddOns** l'ouvre sur **Réglages**. Glisse son titre, ou le bouton de la minicarte, pour le déplacer.

- **Sessions** : ce que chaque session a rapporté et coûté, son résultat, son or au fil du temps et par raison, ses farms, et les sessions d'avant : clique dessus pour en ouvrir une. **Toutes ses sessions** montre l'or de ce personnage sur 30 jours, 3 mois, 1 an ou depuis le début : l'or possédé, et ce qui a été gagné et dépensé par jour, par semaine ou par mois. Le bouton **Tous les personnages**, au-dessus de la liste, montre la même chose pour tous tes personnages réunis, et qui a l'or. **Revenir à la session** ou un clic sur une session revient en arrière.
- **Sessions** et **Donjons** ont une recherche au-dessus de la liste, pour un personnage ou un donjon : n'importe quelle partie du nom, sans majuscules ni accents. La croix l'efface, Échap sort du champ.
- **Tous les farms**, **Monde ouvert** : tes farms, triés par date, par or ou par or par heure ; un second clic sur une colonne inverse la liste. Un farm affiche son or aux prix de l'hôtel des ventes et du vendeur, et son or au fil du temps. Avec un boss ou un rare, **Résumé** le raconte dans l'ordre : chaque boss ou rare avec ce qu'il a laissé, et les autres grosses trouvailles. Sinon, il montre tes meilleures trouvailles. En bas, tes farms au même endroit. **Butin** montre qui a rapporté l'or, puis chaque objet et où il se vend le mieux. Dans ces listes, un dragon doré marque un boss, un dragon argenté un rare ; un rare est reconnu quand son cadavre est ta cible, ou sous la souris, au moment où tu l'ouvres. **Récolte et coffres** réunit plantes, minerais, poissons, peaux et coffres, avec leur total. Dans le monde ouvert, une carte montre ton trajet, où l'or est tombé et les meilleures trouvailles, et le temps passé dans chaque zone s'il y en a plusieurs. À partir du quatrième farm au même endroit, il affiche aussi l'or par heure habituel de ce lieu, d'après les 20 derniers farms avant lui. Les farms seul et en groupe sont comptés à part.
- **Donjons** : une ligne par donjon farmé, le meilleur or par heure en premier, pour voir lequel vaut le coup. Seul et en groupe font deux lignes. Chaque aile du Monastère écarlate a la sienne, au nom de son dernier boss. Les montants sont ceux d'habitude, d'après tes 20 derniers farms là-bas de 5 minutes ou plus, avec Auctionator. Le détail montre aussi la moyenne, coups de chance compris, un graphique avec une barre par farm compté, dès qu'il y en a trois, les meilleures trouvailles, qui rapporte, et les derniers farms : clique dessus pour en ouvrir un. Le petit bouton donjon d'un farm fait le chemin inverse.
- **Ennemis** : tous les ennemis dont tu as ramassé le butin dans tes farms, avec leur or, le nombre de cadavres et l'or par cadavre (à partir de 10 cadavres). Le détail montre où tu les as trouvés et ce qu'ils ont donné, leur peau comprise. Un clic sur un ennemi d'un farm l'ouvre ici.
- Dans le butin d'un farm, clique un objet qui a un prix à l'hôtel des ventes pour le compter au prix du vendeur dans ce farm. Clique encore pour annuler.
- Deux thèmes : **Murgold**, plat et sombre, celui par défaut, et **Forever**, comme le jeu. Choisis dans **Réglages**, puis clique **Recharger** au même endroit, hors combat.
- Clique un graphique pour l'agrandir, et passe la souris dessus pour lire les valeurs exactes.
- **Réglages** permet aussi de cacher le bouton de la minicarte (décoche **Afficher le bouton de la minicarte**), et montre la version de Murgold et ses commandes.
- La corbeille supprime un farm terminé ou une session terminée, après confirmation.

## Comment l'or d'un farm est compté

- Les prix de l'hôtel des ventes sont pris après la commission de 5 %. Le prix du vendeur est utilisé quand il est plus haut, ou quand l'objet ne peut pas être vendu à l'hôtel des ventes ou n'a pas de prix connu.
- Les prix sont fixés à l'arrêt : un ancien farm garde donc son résultat.
- En groupe, seule ta part des pièces compte.
- Les récompenses de quête, les objets fabriqués, les achats et les ventes ne comptent pas.

## Retours

Signale un bug ou propose une amélioration dans les [issues GitHub](https://github.com/bedhev-spec/Murgold/issues).

## Mentions légales

Murgold est un projet de fan non officiel. Il n'est ni affilié à Blizzard Entertainment, ni approuvé par lui. World of Warcraft et Warcraft sont des marques de Blizzard Entertainment, Inc.
