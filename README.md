# Deux Couronnes

Duel médiéval en 3D à la troisième personne. Deux châteaux, une vallée, aucune frontière au départ : les ressources sont mélangées partout, et chacun trace son territoire, le protège, pille et espionne l'autre.

**État : prototype jouable**, contre l'ordinateur ou à deux avec un code. Pour débuter, choisir « Didacticiel » dans le menu : quatorze courtes leçons, qu'on peut passer avec N.

Au premier lancement, l'histoire se raconte toute seule (trois minutes : une bande dessinée animée, puis un court film). Espace ou Échap passe chaque partie, et « Revoir l'histoire » la rejoue depuis le menu.

![La bande dessinée d'ouverture](docs/captures/histoire_bande_dessinee.jpg)

## Jouer

| Ordinateur | À télécharger |
|---|---|
| Windows | **[Deux-Couronnes.zip](https://github.com/Samosa-sys/deux-couronnes/releases/latest/download/Deux-Couronnes.zip)** (contient aussi la version Linux) |
| macOS (puce Apple ou Intel) | **[Deux-Couronnes-macOS.zip](https://github.com/Samosa-sys/deux-couronnes/releases/latest/download/Deux-Couronnes-macOS.zip)** |
| Linux | **[Deux-Couronnes-Linux.zip](https://github.com/Samosa-sys/deux-couronnes/releases/latest/download/Deux-Couronnes-Linux.zip)** |

1. Extraire tout le zip.
2. **Windows** : double-cliquer sur « Deux Couronnes.exe ». Si Windows affiche « Windows a protégé votre ordinateur », choisir « Informations complémentaires », puis « Exécuter quand même ».
3. **macOS** : double-cliquer sur « Deux Couronnes ». La première fois, macOS refuse de l'ouvrir : fermer le message, aller dans Réglages Système, « Confidentialité et sécurité », puis cliquer sur « Ouvrir quand même ». Une souris est conseillée.
4. **Linux** : lancer « Deux Couronnes.x86_64 ».

Ces avertissements viennent de ce que le jeu n'a pas de signature payante. Les versions Windows et macOS n'ont pas encore été essayées sur de vraies machines.

Il n'y a rien à installer.

**À deux** : l'un choisit « Créer un duel à deux » et donne son code, l'autre choisit « Rejoindre avec un code ». Les deux PC doivent être sur le même réseau ; pour essayer sur un seul PC, lancer le jeu deux fois. Si la connexion échoue entre deux PC, autoriser le port UDP 27415 dans le pare-feu de celui qui crée la partie.

| Touche | Action |
|---|---|
| Z Q S D, Maj, Espace, Ctrl | Se déplacer, courir, sauter, rouler |
| Clic gauche, molette, droit | Frapper, coup lourd, bouclier |
| E (maintenir) | Récolter, piller, ouvrir un coffre, prendre la relique |
| 1 2 3 4 | Étendard, piège, palissade, tour de guet |
| Tab | Château : armée, remparts, entraînement |
| R | Domaine : ouvriers, exploitations, gardes |
| T | Arbre des savoirs |
| J | Quêtes et contrats |
| F, H, X | Troupes : suivre, tenir, assaut |
| G | Tir de trébuchet |
| Échap | Pause et réglages |

Si le jeu rame : Réglages, puis Qualité « Légère » et Netteté « 60 % ».

## Lancer depuis les sources

Avec Godot 4.7 installé :

```bash
./jouer.sh
```

Ou ouvrir `jeu/project.godot` dans Godot et appuyer sur F5. Pour refaire les zips à télécharger, une fois les modèles d'export de Godot installés :

```bash
outils/paquet.sh
```

## Dossiers

| Dossier | Contenu |
|---|---|
| `jeu/scripts/commun` | Réglages et équilibrage (`donnees.gd`), sons, réseau, matières |
| `jeu/scripts/monde` | Vallée, ciel, châteaux |
| `jeu/scripts/jeu` | Règles (`partie.gd`), ouvriers et exploitations (`domaine.gd`), apparence selon les savoirs (`tenues.gd`), quêtes (`quetes.gd`), leçons (`didacticiel.gd`), héros, troupes, ordinateur (`bot.gd`), caméra, effets |
| `jeu/scripts/cine` | L'histoire : bande dessinée (`bd.gd`), film et dialogues (`film.gd`), acteurs et caméra (`acteur.gd`, `plateau.gd`), enchaînement (`cinematique.gd`) |
| `jeu/scripts/ui` | Menu, interface, livre du royaume (château, domaine, savoirs, quêtes), repères, carte |
| `jeu/ui` | Matières de l'interface (bois, cuir, parchemin), gravures, dessins de la bande dessinée (`bd`), polices |
| `jeu/shaders`, `jeu/assets` | Rendu, modèles, textures, sons |
| `jeu/tests` | Tests automatiques |
| `outils/` | Fabrication des gravures, des enluminures et des sons |
| `blender/` | Modèles de travail et scripts qui les fabriquent |
| `docs/` | [Règles du jeu](docs/conception.md), [plan du mode solo](docs/la_traque.md), [propositions de départ](docs/propositions.md), [crédits](docs/credits.md) |

**Pour changer l'équilibrage**, presque tout est dans `jeu/scripts/commun/donnees.gd` : coûts, vie, dégâts, revenus, savoirs. La force de l'ordinateur est dans le tableau `ORDI` du même fichier : une ligne par trait de caractère, trois valeurs (facile, normal, difficile). Les quêtes, les contrats et leurs récompenses sont en haut de `jeu/scripts/jeu/quetes.gd`.

## Tester

```bash
jeu/tests/tout.sh
```

```bash
jeu/tests/matchs.sh 1
```

Le premier vérifie les règles, les quêtes, les ouvriers, le duel par code et un match. Le second joue quatre matchs entre ordinateurs (0 facile, 1 normal, 2 difficile).

Pour rejouer tout le didacticiel au clavier et à la souris, sans fenêtre :

```bash
XDG_DATA_HOME=$(mktemp -d) godot --headless --fixed-fps 30 --resolution 1600x900 --path jeu res://tests/eleve.tscn
```

## Refaire un modèle

```bash
blender --background --python blender/scripts/personnages.py -- heros
```

Même principe avec `troupes.py` (soldats), `armes.py`, `chateau.py`, `domaine.py` (exploitations et charrettes), `accessoires.py` et `nature.py`. Les originaux de Poly Haven se récupèrent avec `python3 blender/scripts/telecharger_polyhaven.py`.

## Refaire les images de l'interface

Les gravures sont tirées des modèles du jeu : si un modèle change, il suffit de les refaire. La première commande ouvre une fenêtre et photographie les modèles, la seconde les transforme en gravures coloriées.

```bash
godot --path jeu --resolution 320x200 res://tests/gravures.tscn -- sortie=/tmp/passes
```

```bash
python3 outils/gravures.py /tmp/passes jeu/ui/gravures
```

Pour le bois, le fer, le cuir et la cire, puis le parchemin et les lettrines :

```bash
blender --background --python blender/scripts/interface.py -- /tmp/pieces
```

```bash
python3 outils/enluminures.py /tmp/pieces jeu/ui/matieres
```

## Changer l'histoire

Les textes sont en haut de `jeu/scripts/cine/bd.gd` (récitatifs et bulles) et de `jeu/scripts/cine/film.gd` (dialogues), avec l'instant où chacun apparaît.

Les cases sont des scènes jouées par les modèles du jeu, photographiées puis gravées. Pour les refaire toutes, ou seulement quelques-unes en ajoutant leurs noms (`vallee,serment`) à la fin de chaque commande :

```bash
godot --path jeu --rendering-method forward_plus --resolution 320x200 res://tests/planches.tscn -- sortie=/tmp/cases
```

```bash
python3 outils/planches.py /tmp/cases jeu/ui/bd
```

Les deux musiques sont calées à la seconde sur les images :

```bash
python3 outils/musique_cine.py
```

La couronne brisée, l'enclume et la dalle viennent de `blender/scripts/cinematique.py`.
