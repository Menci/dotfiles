#!/usr/bin/env bash

bind 'set mark-symlinked-directories on' 2>/dev/null
[[ -r "/opt/homebrew/etc/profile.d/bash_completion.sh" ]] && . "/opt/homebrew/etc/profile.d/bash_completion.sh"

alias systemctl='brew services'
alias redns='sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder'
