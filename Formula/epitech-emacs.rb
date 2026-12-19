# Port macOS du paquet `epitech-emacs` du PPA ppa:epitech/ppa (Ubuntu 26.04).
# Sur Ubuntu : Emacs + elpa-tuareg + configuration Epitech/epitech-emacs.
class EpitechEmacs < Formula
  desc "Epitech Emacs configuration (macOS port of the epitech-emacs dump package)"
  homepage "https://github.com/Epitech/epitech-emacs"
  url "https://github.com/Epitech/epitech-emacs.git",
      revision: "1787a2a0ed4a3c1efe7634cbf8286b021dbb9461"
  version "1.22"
  license "MIT"

  depends_on "emacs"

  # Équivalent de elpa-tuareg (mode OCaml) installé par le paquet Ubuntu.
  resource "tuareg" do
    url "https://github.com/ocaml/tuareg.git",
        tag:      "3.1.0",
        revision: "29ed86896e24c9d9d9855cf05ab7a6166a030250"
  end

  def install
    site = share/"emacs/site-lisp/epitech-emacs"
    (site/"epitech").install Dir["src/epitech/*.el"], "LICENSE"
    (site/"site-start.d").install "src/site-start.d/epitech-init.el"

    resource("tuareg").stage do
      (share/"emacs/site-lisp/tuareg").install Dir["*.el"], "COPYING"
    end

    # L'installeur officiel (INSTALL.sh) écrit dans /usr/share/emacs et dans
    # /home/* : ça ne correspond pas à macOS (/Users/*, emacs Homebrew).
    (bin/"epitech-emacs-setup").write <<~SH
      #!/bin/bash
      # Ajoute la configuration Epitech au ~/.emacs de l'utilisateur courant.
      set -e
      EMACSRC="${EMACSRC:-$HOME/.emacs}"
      MARKER=';; Epitech configuration (homebrew)'

      if [ "$1" = "--remove" ]; then
        [ -f "$EMACSRC" ] || exit 0
        tmp="$(mktemp)"
        awk '/^;; Epitech configuration \\(homebrew\\)$/{skip=1} !skip{print} /^;; End Epitech configuration$/{skip=0}' "$EMACSRC" > "$tmp"
        cat "$tmp" > "$EMACSRC" && rm -f "$tmp"
        echo "Configuration Epitech retirée de $EMACSRC"
        exit 0
      fi

      touch "$EMACSRC"
      if grep -qF "$MARKER" "$EMACSRC"; then
        echo "La configuration Epitech est déjà présente dans $EMACSRC"
        exit 0
      fi

      # Heredoc entre quotes : le shell ne touche pas aux backslashes.
      cat >> "$EMACSRC" <<'EOF'
      ;; Epitech configuration (homebrew)
      (add-to-list 'load-path "#{HOMEBREW_PREFIX}/share/emacs/site-lisp/epitech-emacs")
      (load "site-start.d/epitech-init.el")
      ;; OCaml (équivalent elpa-tuareg)
      (add-to-list 'load-path "#{HOMEBREW_PREFIX}/share/emacs/site-lisp/tuareg")
      (autoload 'tuareg-mode "tuareg" "Major mode for OCaml." t)
      (add-to-list 'auto-mode-alist '("\\\\.ml[ilyp]?\\\\'" . tuareg-mode))
      ;; End Epitech configuration
      EOF
      echo "Configuration Epitech ajoutée à $EMACSRC"
    SH
  end

  def caveats
    <<~EOS
      Pour activer la configuration Epitech dans ton ~/.emacs :
        epitech-emacs-setup
      Pour la retirer :
        epitech-emacs-setup --remove

      Raccourci du header Epitech : C-c C-h
    EOS
  end

  test do
    with_env(HOME: testpath.to_s) do
      system bin/"epitech-emacs-setup"
      system bin/"epitech-emacs-setup" # idempotent
    end
    assert_equal 1, (testpath/".emacs").read.scan("Epitech configuration (homebrew)").size

    emacs = Formula["emacs"].opt_bin/"emacs"
    output = shell_output("#{emacs} --batch -Q -l #{testpath}/.emacs " \
                          "--eval '(princ (list (fboundp (quote std-file-header)) " \
                          "(assoc-default \"a.ml\" auto-mode-alist (quote string-match))))'")
    assert_equal "(t tuareg-mode)", output.strip
  end
end
