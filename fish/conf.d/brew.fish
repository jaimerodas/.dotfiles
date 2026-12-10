# Homebrew en el PATH. Va en conf.d y con este nombre para que corra antes que
# mise-activate.fish, el archivo con el que el mise de Homebrew se activa solo.
# mise deja adelante de sus lenguajes todo lo que entra al PATH después de él:
# si Homebrew entrara después, ganarían su node y su python.
eval "$(/opt/homebrew/bin/brew shellenv)"
