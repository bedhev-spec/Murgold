[English](README.md) · **Français**

<img src="logo/c.png" alt="Logo de Murgold : un murloc fermier avec un chapeau de paille, une pièce d'or et du blé doré" width="160">

# Murgold

Murgold enregistre tes farms dans World of Warcraft: Forever et te dit ce qu'ils rapportent : l'or estimé avec les prix de l'hôtel des ventes, et l'or obtenu chez un vendeur.

C'est une première version. Elle n'a été testée que dans un client simulé, pas encore dans le jeu. Son interface est uniquement en français.

## Installation

Il n'y a pas encore de version publiée. Pour l'essayer, ferme le jeu et copie le dossier `Murgold` de ce dépôt dans `Interface/AddOns`.

Les prix de l'hôtel des ventes viennent d'[Auctionator](https://www.curseforge.com/wow/addons/auctionator). Sans lui, Murgold donne seulement le résultat au vendeur.

## Utilisation

1. Tape `/murgold rec` pour commencer un farm. Tu peux le mettre dans une macro.
2. Ramasse ton butin comme d'habitude. Murgold note les objets et les pièces que tu reçois, les ennemis dont tu ramasses le butin, les boss, le temps et le lieu.
3. Tape encore `/murgold rec` pour arrêter. Le résultat s'affiche dans le chat : les deux totaux, l'or par heure avec les prix de l'hôtel des ventes (à partir de 5 minutes), les réparations causées par le farm (non déduites) et les trois ennemis les plus rentables.

Un farm continue après un `/reload` ou une reconnexion, et le temps hors ligne ne compte pas. Un farm sans butin n'est pas gardé. Le jeu n'enregistre les données des addons qu'à la déconnexion ou au `/reload` : un plantage fait donc perdre le farm en cours.

`/murgold`, le bouton de la minicarte et la page dans **Options → AddOns** affichent dans le chat le farm en cours, ou comment en commencer un. Glisse le bouton de la minicarte pour le déplacer.

Il n'y a pas encore de fenêtre : les anciens farms sont gardés, mais rien ne les affiche.

## Comment l'or est compté

- Les prix de l'hôtel des ventes sont pris après la commission de 5 %. Le prix du vendeur est utilisé quand il est plus haut, ou quand l'objet ne peut pas être vendu à l'hôtel des ventes ou n'a pas de prix connu.
- Les prix sont fixés à l'arrêt : un ancien farm garde donc son résultat.
- En groupe, seule ta part des pièces compte.
- Les récompenses de quête, les objets fabriqués, les achats et les ventes ne comptent pas.

## Retours

Signale un bug ou propose une amélioration dans les [issues GitHub](https://github.com/bedhev-spec/Murgold/issues).

## Mentions légales

Murgold est un projet de fan non officiel. Il n'est ni affilié à Blizzard Entertainment, ni approuvé par lui. World of Warcraft et Warcraft sont des marques de Blizzard Entertainment, Inc.
