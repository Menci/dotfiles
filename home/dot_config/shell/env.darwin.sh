#!/bin/sh

export HOMEBREW_BOTTLE_DOMAIN="https://mirrors.tuna.tsinghua.edu.cn/homebrew-bottles"

_dotfiles_path_prepend /opt/homebrew/opt/coreutils/libexec/gnubin
_dotfiles_path_prepend /opt/homebrew/opt/findutils/libexec/gnubin
_dotfiles_path_prepend /opt/homebrew/opt/m4/bin
_dotfiles_path_prepend /opt/homebrew/opt/grep/libexec/gnubin
_dotfiles_path_prepend /opt/homebrew/opt/sqlite/bin
_dotfiles_path_prepend /opt/homebrew/opt/make/libexec/gnubin
_dotfiles_path_prepend /opt/homebrew/opt/gnu-sed/libexec/gnubin
_dotfiles_path_prepend /opt/homebrew/opt/curl/bin
_dotfiles_path_prepend /opt/homebrew/opt/bison/bin
_dotfiles_path_prepend /opt/homebrew/opt/flex/bin
_dotfiles_path_prepend /opt/homebrew/opt/gnu-tar/libexec/gnubin
_dotfiles_path_prepend /opt/homebrew/opt/qt@5/bin
_dotfiles_path_prepend /opt/homebrew/opt/openjdk@21/bin

# An unset XDG_DATA_DIRS stands for /usr/local/share:/usr/share, so a bare
# prepend would drop those defaults.
# https://specifications.freedesktop.org/basedir/0.8/#variables
case ":${XDG_DATA_DIRS:-}:" in
  *:/opt/homebrew/share:*) ;;
  *) export XDG_DATA_DIRS="/opt/homebrew/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" ;;
esac

export LDFLAGS="-L/opt/homebrew/lib"
export CPPFLAGS="-I/opt/homebrew/include"

export CC=clang
export CXX=clang++
