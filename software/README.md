# Software Configuration

This directory contains split configuration files for different types of software packages.

## Files

Each list contains one package identifier per line. Blank lines and lines beginning with `#` are ignored.

### Available Files

- `brew.list` - Homebrew utilities and command-line tools
- `cask.list` - Homebrew desktop applications (GUI apps)
- `npm.list` - Global NPM packages
- `mas.list` - Mac App Store applications
- `gem.list` - Ruby gems

The desktop app list includes the DisplayLink driver. The Homebrew cask
[license](https://www.synaptics.com/products/displaylink-graphics/downloads/macos-connectivity-18)
applies and a restart is required to finish installing it.

## Usage

When running the installation script, you'll be prompted for each software type:

1. **Homebrew utilities** - Command-line tools and utilities
2. **Homebrew desktop apps** - GUI applications
3. **NPM global packages** - Node.js packages installed globally
4. **Mac App Store apps** - Applications from the Mac App Store
5. **Ruby gems** - Ruby packages

Each prompt allows you to choose whether to install that category of software or skip it.
Empty or comment-only lists are skipped without prompting. npm globals use
mise-managed Node, so install Node via the separate mise prompt first.

## Adding Packages

To add packages to any category, edit the corresponding `.list` file and add the package identifier on a new line. The installer attempts to install them when you select that category; check its output for failures.

## Adding New Software Types

To add a new software type:

1. Create a new `.list` file in this directory
2. Add one package per line, with `#` for comments
3. Add the installation call to the `install.sh` script  
4. Ensure the corresponding `require_*` function exists in `lib_sh/requirers.sh`

Example new software type:
```bash
# software/pip.list
# Python packages
requests
flask
pytest
```

Then add to `install.sh`:
```bash
install_packages "pip.list" "require_pip" "Python packages"
``` 