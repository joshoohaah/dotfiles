#!/usr/bin/env bash

###
# convienience methods for requiring installed software
# @author Adam Eivy
###

# source ./echos.sh

# Use arch -arm64 on Apple Silicon to avoid Rosetta issues
if [[ "$(uname -m)" == "arm64" ]]; then
    BREW_CMD="arch -arm64 brew"
else
    BREW_CMD="brew"
fi

# Anything that did not install; install.sh reports these at the end
FAILED_PACKAGES=()

function require_brew() {
    running "brew $1 $2"
    $BREW_CMD list $1 > /dev/null 2>&1
    if [[ ${PIPESTATUS[0]} != 0 ]]; then
        action "brew install $1 $2"
        $BREW_CMD install $1 $2
        if [[ $? != 0 ]]; then
            error "failed to install $1"
            FAILED_PACKAGES+=("$1")
            return 1
        fi
    fi
    ok
}

function require_cask() {
    running "brew check for cask: $1"
    $BREW_CMD list --cask $1 > /dev/null 2>&1
    if [[ ${PIPESTATUS[0]} != 0 ]]; then
        action "brew install --cask $1 $2"
        $BREW_CMD install --cask $1
        if [[ $? != 0 ]]; then
            error "failed to install $1"
            FAILED_PACKAGES+=("$1")
            return 1
        fi
    fi
    ok
}

function require_gem() {
    running "gem $1"
    if [[ $(gem list --local | grep $1 | head -1 | cut -d' ' -f1) != $1 ]]; then
        action "gem install $1"
        gem install $1
    fi
    ok
}

function require_mas() {
    running "mas $1"
    if [[ $(mas list | grep $1 | head -1 | cut -d' ' -f1) != $1 ]]; then
        action "mas install $1"
        mas install $1
    fi
    ok
}

# Global npm packages go into the mise-managed node
function require_npm() {
    running "npm $1"
    if ! mise exec node -- npm list -g --depth 0 "$1" > /dev/null 2>&1; then
        action "npm install -g $1"
        if ! mise exec node -- npm install -g "$1"; then
            error "failed to install $1"
            FAILED_PACKAGES+=("$1")
            return 1
        fi
    fi
    ok
}
