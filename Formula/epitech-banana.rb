# Port macOS de `banana-coding-style-checker` + `epiclang` (ppa:epitech/ppa).
#
# Banana est un plug-in clang compilé pour Linux x86-64 : il ne peut pas se
# charger dans le clang d'Apple. On lance donc epiclang + banana dans un
# conteneur Ubuntu 26.04 (amd64) construit depuis le PPA officiel d'Epitech,
# avec le dossier courant monté au même chemin (messages d'erreur identiques).
class EpitechBanana < Formula
  desc "Epitech Banana coding style checker (epiclang) on macOS, through Docker"
  homepage "https://launchpad.net/~epitech/+archive/ubuntu/ppa"
  url "https://github.com/Epitech/dump.git",
      revision: "356ddd90d6630aaf2e3e6d6fc7dd86075cfa7742"
  version "1.22"
  license "GPL-3.0-only"

  def install
    (libexec/"Dockerfile").write <<~DOCKERFILE
      # Image minimale : même base et mêmes paquets Epitech que le dump Ubuntu.
      FROM ubuntu:resolute
      ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8
      RUN apt-get update \\
       && apt-get install -y --no-install-recommends software-properties-common apt-utils ca-certificates \\
       && add-apt-repository -y -s universe \\
       && add-apt-repository -y -s ppa:epitech/ppa \\
       && apt-get update \\
       && apt-get install -y --no-install-recommends \\
            build-essential make git clang-21 \\
            epiclang banana-coding-style-checker epitech-criterion \\
            libcsfml-dev libncurses-dev valgrind gcovr \\
       && update-alternatives --install /usr/bin/clang clang /usr/bin/clang-21 100 \\
       && update-alternatives --install /usr/bin/clang++ clang++ /usr/bin/clang++-21 100 \\
       && rm -rf /var/lib/apt/lists/*
    DOCKERFILE

    (bin/"epitech-docker").write <<~SH
      #!/bin/bash
      # epitech-docker [--update] [commande...]
      # Lance une commande dans un Ubuntu 26.04 "dump Epitech" (amd64), dans le
      # dossier courant. Sans commande : ouvre un shell.
      set -e
      DEFAULT_IMAGE="epitech-banana:latest"
      IMAGE="${EPITECH_DOCKER_IMAGE:-$DEFAULT_IMAGE}"

      die() { echo "epitech-docker: $*" >&2; exit 1; }

      if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
        echo "usage: epitech-docker [--update] [commande...]"
        echo "  (sans commande)  ouvre un shell Ubuntu 26.04 dans le dossier courant"
        echo "  --update         reconstruit l'image (nouvelle version de banana/epiclang)"
        echo "  EPITECH_DOCKER_IMAGE=epitechcontent/epitest-docker  pour l'image complète de la moulinette"
        exit 0
      fi

      command -v docker >/dev/null 2>&1 || die "Docker introuvable. Installe OrbStack (brew install --cask orbstack) ou Docker Desktop (brew install --cask docker)."
      docker info >/dev/null 2>&1 || die "Docker ne tourne pas : ouvre OrbStack / Docker Desktop (ou 'colima start') puis réessaie."

      build() {
        docker build --platform linux/amd64 "$@" -t "$DEFAULT_IMAGE" "#{opt_libexec}"
      }

      if [ "$1" = "--update" ]; then
        shift
        if [ "$IMAGE" = "$DEFAULT_IMAGE" ]; then build --pull --no-cache; else docker pull --platform linux/amd64 "$IMAGE"; fi
        [ $# -eq 0 ] && exit 0
      fi

      if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
        if [ "$IMAGE" = "$DEFAULT_IMAGE" ]; then
          echo "Première utilisation : construction de l'image $IMAGE (quelques minutes)..." >&2
          build
        else
          docker pull --platform linux/amd64 "$IMAGE"
        fi
      fi

      tty=(-i)
      if [ -t 0 ] && [ -t 1 ]; then tty=(-it); fi
      [ $# -eq 0 ] && set -- bash

      exec docker run --rm "${tty[@]}" --platform linux/amd64 \\
        -v "$PWD:$PWD" -w "$PWD" -e HOME=/tmp \\
        --user "$(id -u):$(id -g)" \\
        "$IMAGE" "$@"
    SH

    # Raccourcis : mêmes commandes que sur le dump Ubuntu, exécutées dans le
    # conteneur. Attention : epiclang produit des binaires Linux, à lancer avec
    # `epitech-docker ./mon_prog`.
    %w[epiclang banana-check-repo].each do |cmd|
      (bin/cmd).write <<~SH
        #!/bin/bash
        exec epitech-docker #{cmd} "$@"
      SH
    end

    (bin/"banana").write <<~SH
      #!/bin/bash
      # banana              : vérifie le projet du dossier courant (Makefile)
      # banana f1.c f2.c    : vérifie seulement ces fichiers
      # banana --update     : met à jour epiclang / banana
      set -e
      case "$1" in
        -h|--help)
          sed -n '2,4p' "$0" | sed 's/^# //'
          exit 0 ;;
        --update)
          exec epitech-docker --update ;;
      esac

      if [ $# -gt 0 ]; then
        exec epitech-docker epiclang -fsyntax-only "$@"
      fi

      if [ ! -f Makefile ] && [ ! -f makefile ] && [ ! -f GNUmakefile ]; then
        echo "banana: pas de Makefile ici. Utilise : banana fichier.c ..." >&2
        exit 1
      fi

      # 1. Vérifie les règles du dépôt (C-O1, C-O4...) AVANT de compiler : sinon
      #    banana-check-repo signale les .o/.d que la compilation vient de créer.
      # 2. Recompile tout avec epiclang (plug-in banana).
      # 3. Nettoie les objets Linux générés pour ne pas polluer le build macOS.
      # shellcheck disable=SC2016 # expansion voulue dans le conteneur
      epitech-docker bash -c '
        repo="$(banana-check-repo . 2>&1 | grep -F "[Banana]" || true)"
        out="$(make -B CC=epiclang -j"$(nproc)" 2>&1 >/dev/null | grep -E "\\[Banana\\]|error:" | sort -u)"
        make fclean >/dev/null 2>&1 || true
        [ -n "$out" ] && echo "$out"
        [ -n "$repo" ] && echo "$repo"
        if [ -z "$out$repo" ]; then echo "Aucune erreur de coding style."; fi
        true
      '
    SH
  end

  def caveats
    <<~EOS
      banana a besoin d'un Docker qui tourne (OrbStack, Docker Desktop ou colima) :
        brew install --cask orbstack
      Le premier lancement construit l'image Ubuntu 26.04 + PPA Epitech (amd64).

      Commandes :
        banana                 vérifie le projet courant (via son Makefile)
        banana main.c          vérifie des fichiers précis
        banana --update        récupère la dernière version de banana
        epiclang main.c        compile avec le plug-in banana (binaire Linux)
        banana-check-repo .    vérifie les fichiers du dépôt (C-O1, C-O4...)
        epitech-docker         shell Ubuntu "dump" dans le dossier courant
        epitech-docker valgrind ./a.out   (valgrind n'existe pas sur macOS ARM)
    EOS
  end

  test do
    assert_match "usage: epitech-docker", shell_output("#{bin}/epitech-docker --help")
    assert_match "banana --update", shell_output("#{bin}/banana --help")
    assert_match "banana-coding-style-checker", (libexec/"Dockerfile").read
  end
end
