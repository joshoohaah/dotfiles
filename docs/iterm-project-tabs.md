# iTerm2 project tabs

The shell configuration uses a deterministic emoji and color for a Git project
directory. It supports normal clones, submodules, and linked worktrees.

## Setup

On a machine using these dotfiles, accept the symlink prompt in `install.sh`.
The installer links `homedir/.shellfn` to `~/.shellfn`; login zsh loads it via
`~/.zprofile` and `~/.profile`. Open a new login shell in iTerm2.

For another zsh setup, copy the **iTerm2 tab labeling** section from
[`homedir/.shellfn`](../homedir/.shellfn), beginning at that heading and ending
before **Ghostty Project Launcher**, into a file sourced by `~/.zshrc`. This
uses the current implementation rather than a separate, potentially stale copy.

The feature requires macOS `md5`, zsh, and iTerm2 for automatic labeling and
tab colors. Automatic hooks do nothing outside iTerm2. The manual `iproj`
command writes terminal escape sequences and is intended for use in iTerm2.

## Usage

- Enter a Git project to label its tab and window title at the next prompt. The
  emoji and color are derived from the project directory's name; projects with
  the same name share an identity.
- Run `iproj .` or `iproj ~/path/to/project` to label and color the tab manually.
- Run `iproj` without arguments to reset the tab and pause automatic labeling
  until the next directory change.
- Run `iproj-list [directory]` to list identities for immediate child Git
  repositories; the directory defaults to the current directory.

The `chpwd` hook detects project changes, and a `precmd` hook reapplies the
title to reduce conflicts with iTerm2 shell integration. Automatic detection
currently suppresses its color output; use `iproj` to apply the color. Leaving
a project resets the automatic label.

## Verification

In an iTerm2 zsh login shell:

```zsh
echo $TERM_PROGRAM       # iTerm.app
command -v md5
iproj-list ~/projects   # choose a directory containing Git repositories
cd ~/projects/example   # tab title should show an emoji and project name
iproj .                 # apply the project color too
iproj                   # reset
```

Tab colors use iTerm2-specific escape sequences and will not work in other
terminal emulators.
