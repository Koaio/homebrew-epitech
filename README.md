# homebrew-epitech

Le **dump Epitech pour macOS** : un tap Homebrew qui reproduit les paquets du PPA
[`ppa:epitech/ppa`](https://launchpad.net/~epitech/+archive/ubuntu/ppa) utilisés par
le [`dump.sh`](https://github.com/Epitech/dump) officiel (Ubuntu 26.04).

| Ubuntu (dump.sh)                  | macOS (ce tap)                        |
| --------------------------------- | ------------------------------------- |
| `add-apt-repository ppa:epitech/ppa` | `brew tap koaio/epitech`           |
| `apt install epitech-cpool`       | `brew install epitech-cpool`          |
| `apt install epitech-emacs`       | `brew install epitech-emacs`          |
| `apt install epitech-vim`         | `brew install epitech-vim`            |
| `banana-coding-style-checker`     | `epitech-banana` (installé par cpool) |
| `snap install teams-for-linux`    | `brew install --cask microsoft-teams` |

## Installation en une commande

```sh
curl -fsSL https://raw.githubusercontent.com/Koaio/homebrew-epitech/master/dump-macos.sh | bash
```

Pas de `sudo` : Homebrew refuse de tourner en root. Le script installe au besoin
les Command Line Tools d'Xcode et Homebrew, puis les trois paquets, configure
emacs/vim, installe OrbStack (Docker, pour banana) et Teams.

Options : `EPITECH_DOCKER=docker|colima|none` pour un autre runtime Docker, `EPITECH_NO_TEAMS=1`.

## Installation manuelle

```sh
brew tap koaio/epitech
brew trust koaio/epitech  # Homebrew récent : autoriser ce tap tiers
brew install epitech-cpool epitech-emacs epitech-vim
epitech-cpool-setup     # clang trouve criterion / CSFML sans -I ni -L
epitech-emacs-setup     # ajoute la config Epitech à ~/.emacs
epitech-vim-setup       # ajoute la config Epitech à ~/.vimrc
epitech-doctor          # vérifie tout
```

## Ce que contient chaque paquet

**epitech-cpool** (Depends du paquet Ubuntu 1.22 → équivalent macOS) :

| Ubuntu                                   | macOS                                         |
| ---------------------------------------- | --------------------------------------------- |
| build-essential                          | Command Line Tools d'Xcode                    |
| git, curl, unzip, tcsh, sudo             | fournis par macOS                             |
| gcovr, tree, x264                        | mêmes formules Homebrew                       |
| libcsfml-dev 3.0.0                       | `csfml` 3.0.0                                 |
| epitech-criterion                        | `criterion`                                   |
| libjpeg / libfreetype / libvorbis        | `jpeg-turbo`, `freetype`, `libvorbis`         |
| libx11-*, libxcb-*, libxi, libxrandr     | inutiles (SFML utilise Cocoa)                 |
| banana-coding-style-checker              | `epitech-banana` (epiclang dans Docker)       |
| valgrind                                 | absent sur Apple Silicon → voir plus bas      |

Il ajoute aussi `epitech-doctor`, `epitech-cpool-setup` et
`share/epitech/env.sh` (`CPATH`, `LIBRARY_PATH`, `GCOV` pour gcovr).

**epitech-emacs** : emacs + [Epitech/epitech-emacs](https://github.com/Epitech/epitech-emacs)
(header `C-c C-h`) + tuareg (équivalent `elpa-tuareg`).

**epitech-vim** : vim + [Epitech/vim-epitech](https://github.com/Epitech/vim-epitech).

Les installeurs officiels de ces configs écrivent dans `/home/*` et
`/usr/share/emacs` : ils ne marchent pas sur macOS. D'où les commandes `*-setup`.

## Coding style (banana)

Banana est un plug-in clang **compilé pour Linux x86-64** : il ne peut pas se
charger dans le clang d'Apple. `epitech-banana` construit donc une petite image
Ubuntu 26.04 depuis le PPA officiel (epiclang, banana, criterion, CSFML,
valgrind) et l'utilise dans le dossier courant :

```sh
banana                 # make -B CC=epiclang + banana-check-repo, puis make fclean
banana main.c src/*.c  # seulement ces fichiers
banana --update        # nouvelle version de banana / epiclang
epitech-docker         # shell "dump Ubuntu" dans le dossier courant
epiclang main.c -o main      # = epitech-docker epiclang ... (binaire Linux)
banana-check-repo .
epitech-docker valgrind ./my_prog
EPITECH_DOCKER_IMAGE=epitechcontent/epitest-docker epitech-docker make re   # image complète de la moulinette
```

Sur Apple Silicon l'image tourne en émulation amd64 (Rosetta) : c'est un peu plus lent.
Active Rosetta dans OrbStack (Settings → System) ou Docker Desktop (Settings → General) :
c'est plus rapide et plus stable (sinon epiclang peut planter de temps en temps avec `Error 139`).

### ⚠️ epiclang produit des binaires **Linux**, pas macOS

Le plug-in banana n'existe qu'en version Linux x86-64 : epiclang tourne donc dans
le conteneur Ubuntu, et tout ce qu'il compile est un exécutable **Linux** (ELF).
Sur ton Mac, le lancer donne :

```
zsh: exec format error: ./my_prog
```

La règle :

| Commande                                | Produit            | Sert à                              |
| --------------------------------------- | ------------------ | ----------------------------------- |
| `make` (clang d'Apple)                  | binaire **macOS**  | lancer et tester ton programme      |
| `banana`, `epiclang`, `epitech-docker make` | binaire **Linux** | vérifier le coding style / la compilation moulinette |

- **Ne mets pas `CC = epiclang` dans ton Makefile** : chaque fichier passerait par
  Docker (lent), tu obtiendrais un binaire Linux inutilisable sur le Mac, et le
  mélange avec des `.o` macOS (ta lib, par exemple) casse l'édition de liens.
  `banana` lance déjà `make -B CC=epiclang` tout seul, dans le conteneur.
- `banana` fait un `make fclean` à la fin. Après un `epitech-docker make re`, fais
  `make fclean` avant de recompiler pour le Mac.
- `file ./my_prog` te dit ce que tu as : `Mach-O … arm64` = Mac, `ELF … x86-64` = Linux
  (à lancer avec `epitech-docker ./my_prog`).
- Pour vérifier seulement le style, sans édition de liens : `epiclang -fsyntax-only -I include src/*.c`.

## Différences à connaître

- **La moulinette compile sous Linux.** Ce qui compile sur ton Mac peut casser
  là-bas (et inversement). Avant de rendre : `epitech-docker make re`.
- **valgrind** n'existe pas sur macOS ARM : `leaks --atExit -- ./prog`,
  `-fsanitize=address`, ou `epitech-docker valgrind ./prog`.
- `clang` est celui d'Apple, pas clang-21. Pour la même version que le dump :
  `brew install llvm@21` (keg-only).

## Publier / mettre à jour le tap

1. Créer le dépôt public **`Koaio/homebrew-epitech`** sur GitHub (le préfixe
   `homebrew-` est obligatoire) et y pousser ce dossier.
2. C'est tout : `brew tap koaio/epitech` marche tout de suite. La CI
   (`.github/workflows/tests.yml`) installe et teste les formules sur un Mac ARM et un Mac Intel.
3. Quand Epitech sort une nouvelle version du PPA : regarder les `Depends`
   (le `.diff.gz` de chaque version sur Launchpad), adapter `epitech-cpool.rb`,
   et monter `version`. Les configs emacs/vim sont figées sur un commit
   (`revision:`) : le changer pour suivre l'upstream.
