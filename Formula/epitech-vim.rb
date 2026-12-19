# Port macOS du paquet `epitech-vim` du PPA ppa:epitech/ppa (Ubuntu 26.04).
# Sur Ubuntu : Depends vim + configuration Epitech/vim-epitech.
class EpitechVim < Formula
  desc "Epitech Vim configuration (macOS port of the epitech-vim dump package)"
  homepage "https://github.com/Epitech/vim-epitech"
  url "https://github.com/Epitech/vim-epitech.git",
      revision: "b97cab4bd988dc2a8432664dd43b4656d9931ce3"
  version "1.22"
  license "MIT"

  depends_on "vim"

  def install
    (share/"vim-epitech").install "epitech.vim", "LICENSE", "README.md"

    # L'installeur officiel (install.sh) suppose des homes en /home/* : il ne
    # marche pas sur macOS (/Users/*). On fournit donc notre propre commande,
    # qui source le fichier directement depuis Homebrew (les mises à jour via
    # `brew upgrade` sont ainsi prises en compte sans rien recopier).
    (bin/"epitech-vim-setup").write <<~SH
      #!/bin/bash
      # Ajoute la configuration Epitech au ~/.vimrc de l'utilisateur courant.
      set -e
      VIMRC="${VIMRC:-$HOME/.vimrc}"
      CONF="#{HOMEBREW_PREFIX}/share/vim-epitech/epitech.vim"
      MARKER='"" Epitech configuration (homebrew)'

      if [ "$1" = "--remove" ]; then
        [ -f "$VIMRC" ] || exit 0
        tmp="$(mktemp)"
        awk '/^"" Epitech configuration \\(homebrew\\)$/{skip=1} !skip{print} /^"" End Epitech configuration$/{skip=0}' "$VIMRC" > "$tmp"
        cat "$tmp" > "$VIMRC" && rm -f "$tmp"
        echo "Configuration Epitech retirée de $VIMRC"
        exit 0
      fi

      touch "$VIMRC"
      if grep -qF "$MARKER" "$VIMRC"; then
        echo "La configuration Epitech est déjà présente dans $VIMRC"
        exit 0
      fi

      cat >> "$VIMRC" <<EOF
      $MARKER
      if filereadable(expand("$CONF"))
          source $CONF
      else
          echoerr "epitech-vim : $CONF introuvable (brew reinstall epitech-vim)"
      endif
      "" End Epitech configuration
      EOF
      echo "Configuration Epitech ajoutée à $VIMRC"
    SH
  end

  def caveats
    <<~EOS
      Pour activer la configuration Epitech dans ton ~/.vimrc :
        epitech-vim-setup
      Pour la retirer :
        epitech-vim-setup --remove
    EOS
  end

  test do
    vimrc = testpath/".vimrc"
    with_env(HOME: testpath.to_s) do
      system bin/"epitech-vim-setup"
      system bin/"epitech-vim-setup" # idempotent
    end
    assert_equal 1, vimrc.read.scan("Epitech configuration (homebrew)").size
    system Formula["vim"].opt_bin/"vim", "-Nes", "-u", share/"vim-epitech/epitech.vim", "-c", "qa!"
  end
end
