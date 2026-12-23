# \\[._.]/ - Hi, I'm the MacOS bot

I will update your MacOS machine with Better™ system defaults, preferences, software configuration and even auto-install some handy development tools and apps that my developer friends find helpful.

This fork requires an Apple Silicon Mac running a native terminal, Git, network access, and administrator access. Review the installer before using it on a new or existing machine.

<!-- START doctoc generated TOC please keep comment here to allow auto update -->
<!-- DON'T EDIT THIS SECTION, INSTEAD RE-RUN doctoc TO UPDATE -->

- [Forget About Manual Configuration!](#forget-about-manual-configuration)
- [Watch me run!](#watch-me-run)
- [Installation](#installation)
  - [What `install.sh` does](#what-installsh-does)
    - [Machine-local overrides](#machine-local-overrides-private--per-machine-settings)
  - [Restoring Dotfiles](#restoring-dotfiles)
- [Updating](#updating)
- [Additional](#additional)
  - [VIM as IDE](#vim-as-ide)
  - [Crontab](#crontab)
  - [Remap Caps-Lock](#remap-caps-lock)
- [Settings](#settings)
  - [Prompt Driven Configuration](#prompt-driven-configuration)
  - [Security](#security)
  - [Mouse and Spotlight](#mouse-and-spotlight)
  - [General System Changes](#general-system-changes)
  - [Finder Configs](#finder-configs)
  - [Dock & Dashboard](#dock--dashboard)
  - [Configuring Hot Corners](#configuring-hot-corners)
  - [Spotlight](#spotlight)
  - [iTerm2](#iterm2)
  - [Time Machine](#time-machine)
  - [Activity Monitor](#activity-monitor)
  - [Dashboard, iCal, TextEdit, and Disk Utility](#dashboard-ical-textedit-and-disk-utility)
  - [Mac App Store](#mac-app-store)
  - [Messages](#messages)
- [Software Installation](#software-installation)
  - [Installation Prompts](#installation-prompts)
- [License](#license)
- [Contributions](#contributions)
- [Loathing, Mehs and Praise](#loathing-mehs-and-praise)
- [Author](#author)
- [¯\\_(ツ)_/¯ Warning / Liability](#%C2%AF%5C%5C_%E3%83%84_%C2%AF-warning--liability)

<!-- END doctoc generated TOC please keep comment here to allow auto update -->

> This fork targets Apple Silicon Macs and a core DevOps stack. See [docs/fork-audit.md](docs/fork-audit.md) for how it differs from upstream and why.

# Forget About Manual Configuration!

Don't you hate getting a new laptop or joining a new team and then spending a whole day setting up your system preferences and tools? Me too. That's why we automate; we did it once and we don't want to have to do it again.

\\[^_^]/ - This started as [Adam Eivy](http://adameivy.com)'s MacOS shell configuration dotfiles but has grown to a multi-developer platform for machine configuration.

When I finish with your machine, you will be able to look at your command-line in full-screen mode like this (running iTerm):

![iTerm Screenshot](img/term.png)

We use [starship](https://starship.rs) for the command prompt; customize it in `configs/starship.toml`. The screenshot is historical and does not necessarily reflect the current tools or theme.

To launch fullscreen, hit `Command + Enter` in iTerm, then use `Command + d` and `Command + D` to create split panes.

\\[._.]/ - I'm so excited I just binaried in my pants!

# Watch me run!

![Running](http://media.giphy.com/media/5xtDarwenxEoFeIMEM0/giphy.gif)

# Installation

> Note: I recommend forking this repo in case you don't like anything I do and want to set your own preferences (and pull request them!)

> ☢️ REVIEW WHAT THIS SCRIPT DOES PRIOR TO RUNNING
> It's always a good idea to review arbitrary code from the internet before running it on your machine with sudo power!
> You are responsible for everything this script does to your machine (see LICENSE)
> The creator of this repo has a high tolerance for nuking his machine and starting over. If you have a low tolerance for this, proceed with caution.

```bash
git clone --recurse-submodules https://github.com/joshoohaah/dotfiles ~/.dotfiles
cd ~/.dotfiles;
# run this using terminal (not iTerm, lest iTerm settings get discarded on exit)
./install.sh
```

## What `install.sh` does

`install.sh` is the setup entry point. Run it from a native Apple Silicon terminal with the repository at `~/.dotfiles`. It requests sudo up front and prompts for several optional steps, but not every change is optional. When you run it, it will:

- If you accept the symlink prompt, **back up** existing dotfiles into `~/.dotfiles_backup/<timestamp>/` and **symlink** entries from `homedir/` into your `$HOME` (except `.gitignore`). See `./restore.sh` to restore backups.
- Prompt to configure your **git identity** (name, email, github username) and write it to `~/.gitconfig.local`, which the provided Git configuration loads via `[include]`.
- Seed your **machine-local override files** (see below) so per-machine, private/proprietary settings stay out of the repo.
- Optionally overwrite `/etc/hosts` using [StevenBlack/hosts](https://github.com/StevenBlack/hosts) (add your own entries in `configs/hosts.local`).
- Install Xcode Command Line Tools and Homebrew if missing, initialize required submodules, and run Homebrew checks and cleanup.
- Optionally apply macOS system tweaks — Finder, Dock, security, and more (see [Settings](#settings)).
- Prompt for nonempty software categories and separately for mise-managed tools, input settings, and other optional setup (see [Software Installation](#software-installation)).

If you accept system configuration, the script also restarts affected apps and runs `brew update`, `brew upgrade`, and `brew cleanup` at the end, regardless of the earlier Homebrew upgrade prompt. Some changes require logout or restart and may depend on macOS version or permissions. Re-running can create additional backups and apply upgrades; review prompts and output each time.

### Machine-local overrides (private / per-machine settings)

Some settings are specific to one machine (work tools, proprietary config) and should not be committed or synced to your other machines. These files live in your home directory outside this repository. The installer creates the shell and ignore files if missing and optionally writes the Git identity; keep their contents private. If you accept Git identity setup and an existing `~/.gitconfig.local` has no `[user]` section, the installer overwrites that file.

| File | Loaded by | Use it for |
|------|-----------|------------|
| `~/.gitconfig.local` | `[include]` in `~/.gitconfig` | git identity + any per-machine git config |
| `~/.gitignore.local` | git's `core.excludesfile` (seeded from the shared `homedir/.gitignore` baseline) | global ignore entries, e.g. internal tool directories |
| `~/.zshrc.local` | `source` at the end of `~/.zshrc` | machine-local shell config, `PATH` entries, completions |

Edit these freely — they belong to you. Keeping machine-specific changes there avoids modifying the tracked templates. `~/.gitignore.local` is a one-time copy of the shared baseline plus your additions; if the baseline changes later you can re-copy the top section.

- The optional font prompt installs Hack Nerd Font. If you choose system configuration, iTerm2 is configured to load preferences from `~/.dotfiles/configs`; restart iTerm2 and adjust its profile if needed.

> Note: if you have problems cloning the submodules behind proxy, you can use this command to convert `git://` to `https://`: `git config --global url.https://github.com/.insteadOf git://github.com/`

> Note: I regularly add new configurations and software, so this repo keeps growing and optimizing. To pull those changes into an existing install at any time, run [`./update.sh`](#updating).

## Restoring Dotfiles

If you accept the symlink prompt, existing dotfiles are backed up under `~/.dotfiles_backup/<timestamp>/`. Restore a backup with `./restore.sh <timestamp>`; it refuses to overwrite regular files or unmanaged symlinks and may prompt to change your login shell.

> The restore script does not currently restore system settings--only your original dotfiles. To restore system settings, you'll need to manually undo what you don't like (so don't forget to fork, review, tweak)

# Updating

Use `install.sh` for the **first-time setup** on a machine; use `update.sh` to **upgrade an existing install** to the latest version of this repo. To update, just run:

```sh
cd ~/.dotfiles
./update.sh
```

`update.sh` runs these steps in order:

1. **Migration** — attempts to move an old identity from tracked `homedir/.gitconfig` to `~/.gitconfig.local` before pulling, when needed.
2. **Pull** — on a feature branch it attempts to stash local work and switch to `main` or `master`, then runs `git pull --rebase --autostash` and updates submodules. Inspect the active branch and stash afterward; submodule errors are reported but do not stop the update.
3. **Re-runs `install.sh`** — interactively, to apply any new config, symlinks, and software prompts.

The updater stops if migration or the pull fails; inspect the output for recovery instructions. The installer may create dotfile backups, but this does not back up all system settings.

# Additional

## VIM as IDE

I am moving away from using `Atom` and instead using `vim` as my IDE. I use Vundle to manage vim plugins (instead of pathogen). Vundle is better in many ways and is compatible with pathogen plugins. Additionally, vundle will manage and install its own plugins so we don't have to use git submodules for all of them.

## Crontab

Run `crontab ~/.crontab` to install the optional nightly Homebrew metadata refresh. This replaces your existing crontab; review and merge it first if you already have scheduled jobs.

## Remap Caps-Lock

- I highly recommend remapping your Caps Lock key to Control per [Dr. Bunsen](http://www.drbunsen.org/remapping-caps-lock/):
  ![Remap Caps Lock](https://raw.githubusercontent.com/atomantic/dotfiles/master/img/remap_capslock.png)

# Settings

When you accept the system configuration prompt, the installer attempts the settings below. Some are legacy macOS preference keys and may no longer take effect on current releases. The input and Touch ID prompts are separate.

## Prompt Driven Configuration

The following will only happen if you agree on the prompt

- overwrite your /etc/hosts file using the [StevenBlack/hosts](https://github.com/StevenBlack/hosts) project. Add custom entries in `./configs/hosts.local`.
- configure your **git identity** (name, email, github username). Your identity is written to `~/.gitconfig.local`, which the provided `~/.gitconfig` pulls in via `[include]`. For multiple identities (e.g. work vs. personal), add an `includeIf` block to `~/.gitconfig.local`, for example:

  ```ini
  [includeIf "gitdir:~/work/"]
    path = ~/.gitconfig.work
  ```

## Security

- Enable firewall
- Enable firewall stealth mode (no response to ICMP / ping requests)
- Disable remote apple events
- Disable remote login
- Touch ID for sudo (optional)
- Disable wake-on LAN
- Disable guest account login

## Mouse and Spotlight

Optional, with its own prompt. Run `./scripts/setup-input.sh` to apply it alone, or add `--undo` to restore the script's macOS defaults (not your previous custom settings).

- Scroll in the traditional (Windows) direction, for both mouse and trackpad
- Open Spotlight with Alt+Space (Option+Space) instead of Command+Space
- Copy a screen clipping with Alt+Shift+S instead of Control+Command+Shift+4

Alt+Tab is not a built-in macOS app-switching shortcut. The installer separately
offers free [Karabiner-Elements](https://karabiner-elements.pqrs.org/) (17 or newer)
to translate it into the native Command+Tab switcher. This switches applications,
not individual windows. Hold Alt and tap Tab to cycle; add Shift to reverse.
Other Option shortcuts remain unchanged outside the switching chord.

To configure it independently:

```bash
brew install --cask karabiner-elements
python3 ./scripts/setup-app-switching.py
```

Open Karabiner-Elements and complete its requested macOS permissions and driver
approval. In **Devices**, enable **Modify events** for the keyboard you use.
Keyboards that also expose a pointing device (such as the Corsair K70) may have
this disabled by default; their keys bypass the Alt+Tab rule until it is enabled.
Rules are added to the selected profile, with existing configuration
backed up. Remove only the dotfiles rule with
`python3 ./scripts/setup-app-switching.py --undo`. No AltTab app is installed.

`./scripts/swap-ctrl-command.py` swaps Control and Command on external keyboards, so Ctrl+C, Ctrl+V, Ctrl+F and Ctrl+L work as on Windows. It asks per keyboard, takes effect at the next login, and also has `--undo`.
With that swap enabled, the physical Control key sends Command, so Control+Tab
invokes the native app switcher and the key labeled Command sends Control.
The Karabiner Alt+Tab rule leaves Control+C, Control+V, and Alt+Space unchanged.
Once **Modify events** is enabled, Karabiner's virtual keyboard can bypass
native per-keyboard modifier swaps. Copy your existing swaps for connected
external keyboards into Karabiner with:

```bash
python3 ./scripts/setup-app-switching.py --sync-control-command
```

This maps physical Control to Command (and Command to Control) for those
keyboards, covering Ctrl+A, Ctrl+T, Ctrl+C, Ctrl+V, and other app shortcuts.
It preserves unrelated mappings and refuses conflicting custom modifier
mappings. Run it again after connecting another swapped keyboard. The built-in
keyboard is not changed. `--undo` removes only Alt+Tab; these per-device
modifier mappings can be edited in Karabiner's **Simple Modifications**.

## General System Changes

- Disable the sound effects on boot
- Expand save panel by default
- Expand print panel by default
- allow 'locate' command
- Save to disk (not to iCloud) by default
- Automatically quit printer app once the print jobs complete
- Display ASCII control characters using caret notation in standard text views
- Disable the crash reporter
- Disable smart quotes as they’re annoying when typing code
- Disable smart dashes as they’re annoying when typing code
- Optionally set the computer label and host name
- Save screenshots to `~/Pictures/Screenshots`

## Finder Configs
- Allow quitting via ⌘ + Q; doing so will also hide desktop icons
- Show hidden files by default
- Show all filename extensions
- Show status bar
- Show path bar
- Display full POSIX path as Finder window title
- When performing a search, search the current folder by default
- Disable the warning when changing a file extension
- Enable spring loading for directories
- Remove the spring loading delay for directories
- Avoid creating .DS_Store files on network volumes
- Automatically open a new Finder window when a volume is mounted
- Use list view in all Finder windows by default
- Disable the warning before emptying the Trash
- Expand the following File Info panes: “General”, “Open with”, and “Sharing & Permissions”

## Dock & Dashboard

- Enable highlight hover effect for the grid view of a stack (Dock)
- Set the icon size of Dock items to 36 pixels
- Change minimize/maximize window effect to scale
- Minimize windows into their application’s icon
- Enable spring loading for all Dock items
- Show indicator lights for open applications in the Dock
- Don’t animate opening applications from the Dock
- Speed up Mission Control animations
- Don’t automatically rearrange Spaces based on most recent use
- Remove the auto-hiding Dock delay
- Remove the animation when hiding/showing the Dock
- Keep the Dock visible at the bottom of the screen
- Make Dock icons of hidden applications translucent
- Make Dock more transparent

## Configuring Hot Corners

- Top left screen corner → Mission Control
- Top right screen corner → Desktop
- Bottom right screen corner → Start screen saver

## Spotlight

- Restart the Spotlight metadata service (the script does not rebuild the index)
- Make sure indexing is enabled for the main volume

## iTerm2

- Configure iTerm2 to load its preferences from `configs/com.googlecode.iterm2.plist`, if present.
- Project tabs are labeled by the shell configuration; see [iTerm2 project tabs](docs/iterm-project-tabs.md).

## Time Machine

- Prevent Time Machine from prompting to use new hard drives as backup volume
- Audit conservative exclusions for regenerable caches, downloaded models, and
  developer build products (`install.sh` prompts to run this, or run it directly):

  ```bash
  ./scripts/setup-timemachine-exclusions.sh
  ```

- Apply missing fixed-path exclusions after reviewing the report:

  ```bash
  ./scripts/setup-timemachine-exclusions.sh --apply
  ```

  Applying exclusions requires Terminal to have Full Disk Access. The script is
  idempotent and discovers `node_modules`, Swift `.build`, pnpm, Turbo, and Parcel
  caches under `~/github.com` and `~/gitlab.com` by default; use `--project-root PATH`
  (repeatable) to scan other roots. It deliberately preserves source, Git
  worktrees, virtual environments, conversations, generated media, Xcode
  archives, simulator device data, and cloud-synced user files.

  Exclusions limit future backup growth but do not delete existing Time Machine
  history. Time Machine also needs enough free space on the source Data volume to
  create a local APFS snapshot before a backup can begin.

## Activity Monitor

- Show the main window when launching Activity Monitor
- Set the Activity Monitor Dock icon to disk activity
- Show all processes in Activity Monitor
- Sort Activity Monitor results by CPU usage

## Dashboard, iCal, TextEdit, and Disk Utility

- Use plain text mode for new TextEdit documents
- Open and save files as UTF-8 in TextEdit
- Enable the debug menu in Disk Utility

## Mac App Store

- Enable the WebKit Developer Tools in the Mac App Store
- Enable Debug Menu in the Mac App Store

## Messages

- Disable automatic emoji substitution (i.e. use plain text smileys)
- Disable smart quotes as it’s annoying for messages that contain code


# Software Installation

`install.sh` installs Homebrew first, then prompts for each nonempty list below. It separately prompts to install Node, Python, Go, Terraform and tflint through mise using `configs/mise.toml`; some entries track the latest or a major release rather than a fixed version.

Additional software is configured in simple list files within the `software/` directory and can be customized in your own fork/branch:

- `software/brew.list` - Homebrew utilities and command-line tools
- `software/cask.list` - Homebrew desktop applications (GUI apps)
- `software/npm.list` - Global NPM packages
- `software/mas.list` - Mac App Store applications  
- `software/gem.list` - Ruby gems

Each file contains one package per line, with `#` for comments.

The desktop apps list includes the DisplayLink driver. Installing it accepts
[Synaptics' license](https://www.synaptics.com/products/displaylink-graphics/downloads/macos-connectivity-18)
and requires a restart to finish installation.

## Installation Prompts

When running the installation script, you'll be prompted for each software type:

1. **Homebrew utilities** - Command-line tools and utilities
2. **Homebrew desktop apps** - GUI applications
3. **NPM global packages** - Node.js packages installed globally
4. **Mac App Store apps** - Applications from the Mac App Store
5. **Ruby gems** - Ruby packages

Each prompt allows you to choose whether to install that category of software or skip it.
Empty or comment-only lists are skipped without a prompt. npm global installation uses mise-managed Node; install Node through mise first if you add npm packages. The installer also offers to create a rootful Podman machine when Podman is available and no machine exists.

# License

This project is licensed under ISC. Please fork, contribute and share.

# Contributions

Contributions are always welcome in the form of pull requests with explanatory comments.

Please refer to the [Contributor Covenant](CODE_OF_CONDUCT.md)

# Loathing, Mehs and Praise

1. Loathing should be directed into pull requests that make it better. woot.
2. Bugs with the setup should be put as GitHub issues.
3. Mehs should be > /dev/null
4. Praise should be directed to [![@antic](https://img.shields.io/twitter/follow/antic.svg?style=social&label=@antic)](https://twitter.com/antic)

# Author

More here: https://adameivy.com

# ¯\\_(ツ)_/¯ Warning / Liability

> Warning:
> The creator of this repo is not responsible if your machine ends up in a state you are not happy with. If you are concerned, look at the code to review everything this will do to your machine :)
