## Dotfiles setup

### Initial setup on a new machine

1. **Clone the dotfiles repository**

   ```bash
   git clone https://github.com/chancesmith/dotfiles.git ~/dotfiles
   ```

2. **Install stow** (if not already installed)

   ```bash
   brew install stow       # Mac
   omarchy pkg add stow    # Omarchy
   ```

3. **Link the packages for this computer**

   ```bash
   cd ~/dotfiles && ./install -n   # show what would change
   ./install
   ```

   It links the Mac packages on a Mac and the Linux ones on Linux. Don't use
   `stow */`: that links every system's packages.

   Set the git email for this computer. It stays out of this public repo, and git
   refuses to commit without it:

   ```bash
   git config --file ~/.gitconfig.local user.email you@example.com
   ```

4. **Install Hammerspoon** (Mac)

   - Download the [latest version of Hammerspoon](https://github.com/Hammerspoon/hammerspoon/releases)
   - Move to Applications/
   - Launch it and grant necessary permissions

5. **Reload shell**
   ```bash
   exec zsh
   ```

### Managing individual packages

If you need to stow or unstow a specific directory:

```bash
cd ~/dotfiles
stow -vSt ~ hammerspoon  # Stow hammerspoon
stow -vD -t ~ vim        # Unstow vim
```

### Omarchy

- `omarchy/` holds config shared by Omarchy machines.
- `./install --apps` installs the apps in `apps/omarchy` (every Omarchy machine) and `apps/<hostname>`.

### Dropbox without all the files

- **Linux:** list the folders to keep in `~/.config/dropbox-keep`, then run `dropbox-keep` to preview and `dropbox-keep --apply` to stop syncing the rest here. A folder added on another computer still syncs until you run it again.
- **Mac:** in Dropbox settings, set new files to online-only by default.
