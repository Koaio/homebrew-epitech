# Port macOS du méta-paquet `epitech-cpool` du PPA ppa:epitech/ppa (v1.22).
#
# Depends Ubuntu → équivalent macOS :
#   build-essential               → Xcode Command Line Tools (clang, make)
#   git, curl, unzip, tcsh, sudo  → fournis par macOS
#   gcovr                         → gcovr
#   libcsfml-dev / -doc (3.0.0)   → csfml (3.0.0)
#   libjpeg-dev                   → jpeg-turbo
#   libfreetype-dev               → freetype
#   libvorbis-dev                 → libvorbis
#   libopenal-dev                 → (sfml/csfml embarquent leurs dépendances audio)
#   libx11-*, libxcb-*, libxi,
#   libxrandr                     → inutiles : SFML utilise Cocoa sur macOS
#   x264, tree                    → x264, tree
#   epitech-criterion             → criterion
#   banana-coding-style-checker   → epitech-banana (epiclang via Docker)
#   valgrind                      → indisponible sur Apple Silicon : `leaks`,
#                                   -fsanitize=address, ou `epitech-docker valgrind`
#   locales, net-tools            → sans objet sur macOS
class EpitechCpool < Formula
  desc "Epitech dump cpool meta-package (macOS port of ppa:epitech/ppa epitech-cpool)"
  homepage "https://github.com/Epitech/dump"
  url "https://github.com/Epitech/dump.git",
      revision: "356ddd90d6630aaf2e3e6d6fc7dd86075cfa7742"
  version "1.22"
  license "GPL-3.0-only"

  depends_on "criterion"
  depends_on "csfml"
  depends_on "epitech-banana"
  depends_on "freetype"
  depends_on "gcovr"
  depends_on "jpeg-turbo"
  depends_on "libvorbis"
  depends_on "tree"
  depends_on "x264"

  uses_from_macos "curl"
  uses_from_macos "unzip"

  def install
    doc.install "README.md", "dump.sh"

    # Sur Ubuntu, -lcriterion / <CSFML/Graphics.h> marchent sans option car tout
    # est dans /usr. Le clang d'Apple ne regarde pas dans le préfixe Homebrew
    # (/opt/homebrew sur Apple Silicon) : sans ces variables, les Makefile
    # Epitech échouent avec "criterion/criterion.h file not found".
    (share/"epitech/env.sh").write <<~SH
      # Environnement "dump Epitech" pour macOS (installé par epitech-cpool).
      # Idempotent : sourcé à la fois par ~/.zprofile et ~/.zshrc sans doublons.
      case ":${CPATH:-}:" in
        *":#{HOMEBREW_PREFIX}/include:"*) ;;
        *) export CPATH="#{HOMEBREW_PREFIX}/include${CPATH:+:$CPATH}" ;;
      esac
      case ":${LIBRARY_PATH:-}:" in
        *":#{HOMEBREW_PREFIX}/lib:"*) ;;
        *) export LIBRARY_PATH="#{HOMEBREW_PREFIX}/lib${LIBRARY_PATH:+:$LIBRARY_PATH}" ;;
      esac
      # gcovr + clang d'Apple : il faut le gcov de LLVM, pas celui de GCC.
      export GCOV="${GCOV:-xcrun llvm-cov gcov}"
    SH

    (bin/"epitech-cpool-setup").write <<~SH
      #!/bin/bash
      # Charge l'environnement Epitech dans les fichiers de démarrage du shell
      # (.zshrc aussi : tmux, VS Code... n'ouvrent pas de shell de login).
      set -e
      LINE='[ -f "#{HOMEBREW_PREFIX}/share/epitech/env.sh" ] && . "#{HOMEBREW_PREFIX}/share/epitech/env.sh" # epitech-cpool'
      for rc in "$HOME/.zprofile" "$HOME/.zshrc" "$HOME/.bash_profile" "$HOME/.bashrc"; do
        touch "$rc"
        if grep -qF "# epitech-cpool" "$rc"; then
          echo "Déjà configuré : $rc"
        else
          printf '\\n%s\\n' "$LINE" >> "$rc"
          echo "Ajouté à $rc"
        fi
      done
      echo "Ouvre un nouveau terminal (ou fais : . #{HOMEBREW_PREFIX}/share/epitech/env.sh)"
    SH

    (bin/"epitech-doctor").write <<~SH
      #!/bin/bash
      # Vérifie que l'environnement "dump Epitech" macOS est fonctionnel.
      . "#{HOMEBREW_PREFIX}/share/epitech/env.sh"
      ok()  { printf '  \\033[32m✔\\033[0m %s\\n' "$1"; }
      ko()  { printf '  \\033[31m✘\\033[0m %s\\n' "$1"; fail=1; }
      fail=0
      tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

      echo "Outils :"
      for t in clang make git gcovr tree x264 tcsh banana epitech-docker; do
        if command -v "$t" >/dev/null 2>&1; then ok "$t"; else ko "$t introuvable"; fi
      done
      for t in emacs vim; do
        if command -v "$t" >/dev/null 2>&1; then ok "$t"; else echo "  - $t non installé (brew install epitech-$t)"; fi
      done

      echo "Compilation :"
      printf '#include <criterion/criterion.h>\\nTest(doctor, ok) { cr_assert_eq(1, 1); }\\n' > "$tmp/t.c"
      if clang "$tmp/t.c" -o "$tmp/t" -lcriterion 2>"$tmp/err" && "$tmp/t" >/dev/null 2>&1; then
        ok "criterion (clang t.c -lcriterion)"
      else
        ko "criterion : $(head -1 "$tmp/err")"
      fi
      printf '#include <CSFML/Graphics.h>\\nint main(void) { sfClock *c = sfClock_create(); sfClock_destroy(c); return 0; }\\n' > "$tmp/s.c"
      if clang "$tmp/s.c" -o "$tmp/s" -lcsfml-graphics -lcsfml-window -lcsfml-system 2>"$tmp/err" && "$tmp/s"; then
        ok "CSFML 3 (-lcsfml-graphics -lcsfml-window -lcsfml-system)"
      else
        ko "CSFML : $(head -1 "$tmp/err")"
      fi

      echo "Coding style (Docker) :"
      if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
        ok "Docker tourne"
      else
        ko "Docker absent ou arrêté (brew install --cask orbstack, puis ouvre OrbStack)"
      fi

      grep -qsF "# epitech-cpool" "$HOME/.zprofile" || echo "  - Lance 'epitech-cpool-setup' pour charger l'environnement dans tes terminaux."
      exit $fail
    SH
  end

  def caveats
    <<~EOS
      Pour que clang trouve criterion et CSFML sans option (comme sur le dump Ubuntu) :
        epitech-cpool-setup
      Pour tout vérifier :
        epitech-doctor
    EOS
  end

  test do
    ENV["CPATH"] = HOMEBREW_PREFIX/"include"
    ENV["LIBRARY_PATH"] = HOMEBREW_PREFIX/"lib"

    (testpath/"t.c").write <<~C
      #include <criterion/criterion.h>
      Test(cpool, works) { cr_assert_eq(2 + 2, 4); }
    C
    system ENV.cc, "t.c", "-o", "t", "-lcriterion"
    # Criterion a besoin d'un socket Unix dans /tmp, interdit par le bac à sable
    # de `brew test` : on liste seulement les tests. La CI les exécute à part.
    assert_match "cpool: 1 test", shell_output("./t --list")

    (testpath/"s.c").write <<~C
      #include <CSFML/Graphics.h>
      int main(void) { sfClock *c = sfClock_create(); sfClock_destroy(c); return 0; }
    C
    system ENV.cc, "s.c", "-o", "s", "-lcsfml-graphics", "-lcsfml-window", "-lcsfml-system"
    system "./s"

    with_env(HOME: testpath.to_s) { system bin/"epitech-cpool-setup" }
    assert_match "epitech-cpool", (testpath/".zprofile").read
  end
end
