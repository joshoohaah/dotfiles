# Fork audit, December 2026

This fork was last touched in September 2018. It has now been merged with
`atomantic/dotfiles` `main` (351 commits) and cut down to a core DevOps stack
for an Apple Silicon MacBook Pro on macOS 15 or later.

The old content is still in git history: `git show b5b7567:<path>`.

## Broken or unsafe, now fixed

| Was | Problem | Now |
|---|---|---|
| `/usr/local` paths | Intel Homebrew location | `/opt/homebrew` |
| `proxyon_health` at shell start, `.npmrc` proxy | Sent all traffic to a GE proxy that is unreachable elsewhere | `proxyon` / `proxyoff`, with `PROXY_URL` in `~/.zshrc.local` |
| `strict-ssl=false`, `http.sslVerify=false` | TLS checks switched off for npm and git | Removed |
| `SSL_CERT_FILE=~/.ssh/cacert-vagrant.pem` | Breaks HTTPS when the file is missing | Removed |
| `.` in `PATH` | Runs whatever is in the current directory | Removed |
| GE name and email in `.gitconfig` | Wrong identity on every commit | `~/.gitconfig.local`, not tracked |
| `gh()` shell function | Hid the GitHub CLI | Removed |
| Most custom functions | Depended on helpers that were never committed, reset many repos at once, or served dropped tools (Ruby, Rails, Elm) | Removed, or rewritten where useful |
| `nvram boot-args="-v"` | Blocked by the default Apple Silicon security policy | Removed |
| Firewall through `com.apple.alf` | Ignored since macOS 15 | `socketfilterfw` |
| Passwordless sudo | Any process could become root | Touch ID for sudo |
| `push.default = matching` | One `git push` could push several branches | `simple` |
| `ls -G` with GNU coreutils first on `PATH` | Means "hide group" there, not "colour" | `--color=auto` |

## Stale software

| Was | Status | Now |
|---|---|---|
| Atom, Flowdock, ChefDK | Discontinued | VS Code, Slack, dropped |
| Vagrant, VirtualBox, Test Kitchen, Berkshelf | Not part of this workflow any more | Docker Desktop, kind |
| nvm, rbenv, rvm | One manager per language | mise (`configs/mise.toml`) |
| `terraform` from Homebrew | No longer in Homebrew core | mise |
| powerlevel10k | README says very limited support | starship |
| z-zsh, autojump | Two tools for one job | zoxide |
| ccat, vtop, tldr | Unmaintained or replaced | bat, btop, tlrc |
| git-up gem | Abandoned | `git up`, `gup` |
| `aws-tools/` token scripts | GE-specific | `aws` plugin: `asp <profile>`, `acp <profile>` |
| syntastic, neocomplete | No longer maintained | ALE |
| `docker` cask | Renamed | `docker-desktop` |
| Box Sync, Dashlane, Evernote, SizeUp, GPG Suite, XQuartz | Not core, or gone from Homebrew | Dropped |

## Kept from the fork

- Git, Homebrew and general aliases: `homedir/.shellaliases_additional`
- Working functions: `homedir/.shellfn_additional`
- VS Code as git diff and merge tool, screenshots in `~/Pictures/Screenshots`,
  and the extra vim plugins that still work

Both `_additional` files load after oh-my-zsh, so your names win. Note that
`gco` is `git commit` here, not `git checkout`, and `k` is now `kubectl`
instead of `kitchen`.

## Staying current

```sh
git remote add upstream https://github.com/atomantic/dotfiles.git  # once
git upm                                                            # fetch and merge upstream
```
