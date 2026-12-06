# Append to ~/.bashrc (do not execute directly).
alias ll='ls -alFh'
alias gs='git status -sb'
alias ..='cd ..'
export HISTSIZE=100000 HISTFILESIZE=100000 HISTCONTROL=ignoreboth:erasedups
shopt -s histappend
