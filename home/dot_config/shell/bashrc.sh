#!/usr/bin/env bash

if [ "${_DOTFILES_BASHRC_LOADED:-}" != 1 ]; then
  _DOTFILES_BASHRC_LOADED=1

  . "$HOME/.config/shell/env.sh"
  # fnm v1.39's initial `--use-on-cd` switch writes `Using Node ...` at the Error
  # log level to route it to stderr, bypassing `--log-level error`. Start with
  # `quiet` for the initial switch, then raise `FNM_LOGLEVEL` to `error` so `cd`
  # switches stay silent while errors remain visible.
  # https://github.com/Schniz/fnm/blob/d2555b46362ad8888213b76822631561371ce199/src/commands/use.rs#L102-L108
  fnm_env="$(fnm env --use-on-cd --log-level quiet --shell bash)"
  eval "$fnm_env"
  export FNM_LOGLEVEL="error"
  unset fnm_env
  _dotfiles_path_prepend "$HOME/.local/bin"
  . "$HOME/.config/shell/aliases.sh"

  eval "$(starship init bash)"
fi
