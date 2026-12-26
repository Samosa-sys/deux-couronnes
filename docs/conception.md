# Règles de Deux Couronnes

## L'histoire

Deux peuples se partageaient la vallée : ceux du Couchant et ceux du Levant. Un seul roi, Aldric, leur avait fait jurer au vieux cercle de pierres de ne jamais se la disputer. La nuit de sa mort, sans héritier, la relique du serment a disparu. Chaque peuple a accusé l'autre. La couronne a été brisée en deux, et chacun a reforgé la sienne.

Ni l'un ni l'autre n'a volé la relique. Une silhouette encapuchonnée l'a toujours. Vingt ans plus tard, quand les deux souverains se retrouvent enfin au cercle pour en parler, c'est sa flèche qui déclenche la bataille. Personne ne l'a vue.

L'histoire explique les règles : pas de frontière au départ, des ressources mélangées, un cercle ancien, une relique perdue, des espions partout.

## L'idée

Personne ne possède la vallée au départ. Chaque camp trouve une partie de ce qu'il lui faut près de l'autre. Il faut donc sortir, prendre, garder et voler, du début à la fin.

## Frontières

- Un **étendard** (40 bois, 20 pierre) crée un territoire de 17 m autour de lui. La limite se voit au sol et sur la carte.
- Un gisement dans ta frontière devient une exploitation : tes ouvriers y travaillent seuls.
- On ne bâtit pas chez l'ennemi : il faut d'abord abattre son étendard.
- Pièges, palissades et tours de guet se posent seulement chez toi.

## Ouvriers et exploitations

- On commence avec 3 ouvriers. Il y a 6 places, puis 9 et 12 avec de meilleurs remparts. On dit combien on en veut, et le château les engage (25 bois, 10 or) et remplace les morts dès qu'il peut payer.
- **Sans réglage**, ils se répartissent selon ce qui manque. On peut choisir une ressource à récolter d'abord, ou fixer leur nombre sur chaque exploitation.
- **La récolte voyage** : elle s'entasse sur place, puis une charrette la rapporte au château. Une charrette arrêtée en route est perdue, et l'ennemi empoche sa charge.
- **Trois niveaux** par exploitation : plus de places, un meilleur rendement, de plus grosses charges. Au troisième, une tourelle tire sur les ennemis.
- **Protection** : poster des soldats en garde, bâtir une tour de guet, piéger le chemin. Les ouvriers fuient quand l'ennemi approche, et une alerte prévient le joueur.
- Récolter à la main reste possible, surtout utile au début et pour piller.

## Ce qui se voit

Chaque amélioration change l'apparence du royaume.

| | Niveau 1 | Niveau 2 | Niveau 3 |
|---|---|---|---|
| Fantassins | Guerrier | Spadassin | Chevalier |
| Tireurs | Archer | Arbalétrier | Maître arbalétrier |
| Remparts | Palissade de bois | Enceinte de pierre | Forteresse royale |
| Bois | Coupe de bois | Scierie | Grande scierie |
| Pierre | Carrière | Carrière à grue | Maison des tailleurs |
| Fer | Trou de mine | Mine étayée | Mine et fonderie |
| Or | Orpaillage | Mine d'or | Hôtel des monnaies |

Chacun des dix-huit savoirs a aussi son signe : nouvelles épées, mailles, capes, braseros, trébuchet dans la cour, tours de pierre, espions masqués… La fiche du savoir l'annonce sous « À voir ».

## Ce qui force le contact

- **Pillage** : miner chez l'ennemi prend dans ses réserves, et il est prévenu.
- **Caravane** : toutes les 60 à 80 secondes, elle traverse la vallée. Les deux joueurs sont prévenus.
- **Charrettes** : les arrêter prive l'ennemi de sa récolte.
- **Filon d'or central**, plus riche que les autres.
- **Espion** (50 or) : il va fouiller la bibliothèque ennemie et rapporte un savoir déjà étudié, ou de l'or.
- **Mort du souverain** : il perd un quart de son fer et de son or au profit du vainqueur, puis revient après 6 secondes.

## Combat

Trois coups enchaînés, un coup lourd qui traverse en partie le bouclier, une roulade qui rend intouchable un instant. L'endurance limite tout.

## Château

- Trois niveaux de remparts. Chaque niveau renforce la porte, ajoute 4 places d'armée et 3 places d'ouvriers.
- Des archers tirent depuis la porte. Si tu as moins de 3 soldats, un volontaire arrive toutes les 18 secondes.
- **Victoire** : briser la porte, puis détruire le donjon. Après 10 minutes, les murs s'usent et les sièges frappent de plus en plus fort.

## Arbre des savoirs

Dix-huit savoirs, trois branches. Chacun s'étudie une fois (15 à 45 secondes) et dure toute la partie. Un savoir ouvre ceux qui le suivent ; pour le dernier de la branche, il faut avoir suivi les deux chemins.

| | Forge | Siège | Royaume |
|---|---|---|---|
| Départ | Lames trempées | Béliers | Arpentage |
| Chemin 1 | Cottes de mailles, puis Marche forcée | Flèches de feu, puis Arcs longs | Outils affûtés, puis Comptoirs |
| Chemin 2 | Souffle long, puis Acier de maître | Maçonnerie, puis Trébuchet | Pièges savants, puis Maîtres espions |
| Sommet | Garde royale | Feu grégeois | Toile d'espions |

## L'ordinateur

Il suit une stratégie parmi trois (épée, siège ou ruse), qui change d'une partie à l'autre. Il joue avec les mêmes règles que toi, mais plus ou moins vite et plus ou moins fort :

| | Facile | Normal | Difficile |
|---|---|---|---|
| Temps entre deux achats | 10 s | 6 s | 3,4 s |
| Ce que ses ouvriers rapportent vraiment | 40 % | 55 % | 70 % |
| Force de ses coups | 30 % | 50 % | 70 % |
| Dégâts que tu fais à ses murs | x 1,7 | x 1,3 | normal |
| Soldats au plus | 6 | 11 | sans limite |
| Premier assaut de ton château | après 16 min | après 10 min 40 | après 7 min |
| Murs et équipement au plus | niveau 2 | niveau 3 | niveau 3 |

Tout se règle dans le tableau `ORDI` de `jeu/scripts/commun/donnees.gd`.

## Quêtes

**Dans la vallée**, une à la fois, visible par les deux joueurs. Le premier qui réussit prend tout. La première arrive après environ une minute.

- **Le repaire des bandits** : quatre bandits gardent un coffre. Une fois battus, n'importe qui peut l'ouvrir.
- **La relique perdue** : la rapporter dans son château. Le porteur est plus lent et visible sur la carte ; s'il meurt, elle tombe. Récompense : un savoir offert.
- **Le cercle ancien** : le tenir 20 secondes. Si l'ennemi y est aussi, plus rien n'avance. Récompense : trois soldats.

**Les contrats** sont personnels : deux à la fois, l'un pour développer son royaume, l'autre pour aller chercher l'ennemi. Il y en a seize, et chaque contrat rempli est remplacé.

## Didacticiel

Quatorze leçons dans une vallée sans danger : bouger, récolter, comprendre les réserves, tracer sa frontière, diriger ses ouvriers, piéger, se battre, protéger, recruter, commander, étudier, voler et piller, faire une quête, prendre le château. Chaque leçon attend que l'action soit faite, et donne les ressources nécessaires. On ne peut pas y mourir.

## Pas encore dans le prototype

- Le jeu par Internet. Le code marche sur un même réseau.
- Une manette.
