# Dotfiles Setup
## Just use Linux
Use WSL2 on Win10/11. I tried just Windows and just no.

## clone dotfiles
```shell
git clone https://github.com/Mokronos/.dotfiles.git
```
## install some basic stuff

**install other stuff with script:**
```shell
chmod +x install
```
```shell
./install
```

## Private machine configuration

All branches of this repository are public. Keep company identities, private
hosts, project infrastructure, and credentials out of files and commit messages.

The shared Git config uses the personal identity by default and includes
`~/.config/git/config.local` before its GitHub-specific personal identity rules.
On a work machine, create that local file with `[user]` settings for the work
identity; GitHub repositories continue to use the personal identity. Keep any
private host or directory matching rules in that local file too. Run
`stow --restow git` from `~/.dotfiles` to link the shared configuration, then
check `git config --show-origin --get user.email` inside representative work
and personal repositories before committing.

`*.local` and `.env` files are ignored as an additional safeguard. Store private
configuration outside this repository whenever possible; ignore rules do not
protect already tracked files or commit messages.

OpenCode's application configuration is no longer managed by this repository.
When updating an existing installation, remove only links whose targets are
inside `~/.dotfiles/opencode/`; keep independently managed settings, plugins,
credentials, and session data.

## User commands

`~/.local/bin` is a real directory for user-installed commands. The `bin`
package uses Stow's `--no-folding` option to link maintained scripts individually;
downloaded binaries and installer-managed links stay outside the repository.

`./install` migrates the old directory-wide symlink automatically. To migrate
and relink only the `bin` package, run:

```shell
./install sync-bin
```

The migration moves untracked entries (including ignored files) from
`bin/.local/bin` into the real `~/.local/bin`, preserving their permissions and
symlink targets. Tracked scripts remain in the repository. Conflicting destination
files are reported before any files are moved. Run this once on each machine
after updating its dotfiles branch.

## Hex dictation

Alt+Space activates Hex through Hyprland's global-shortcut portal. Install Hex
separately; its installer provides the background service and login autostart.

The `systemd` package includes `hex.service.d/cpu.conf`, which sets
`GGML_VK_VISIBLE_DEVICES` to an empty value. Speech models run on the CPU instead
of reserving GPU memory. Hex's window can still use the GPU for rendering.

To apply this override to an existing installation without restowing everything:

```shell
cd ~/.dotfiles
stow --restow --no-folding systemd
systemctl --user daemon-reload
systemctl --user restart hex.service
```

## T3 Code Nightly desktop

The `bin` package provides the `t3code-nightly` command, desktop launcher, and
icon for the official nightly AppImage at
`~/.local/share/t3code/T3-Code-Nightly.AppImage`. Install the initial AppImage
from [T3 Code's releases](https://github.com/pingdotgg/t3code/releases).

T3's built-in updater handles subsequent releases. Keep the desktop update
channel on **Nightly** and the AppImage user-owned and writable.

Do not install `t3code-nightly-bin` alongside this launcher: the extracted
Arch package disables T3's built-in Linux updater.

## Install agent skills

Only `config-dotfiles`, the skill about this repo, lives here in `skills/`. All other skills live in [mokronos/skills](https://github.com/mokronos/skills), whose README has the install commands.

`./install` symlinks the skill here to `~/.agents/skills/config-dotfiles`, where Codex and OpenCode load it, and links `~/.claude/skills/config-dotfiles` to that for Claude Code. Edits in the repo apply immediately.

## Agent instructions

`agents/base.AGENTS.md` holds the global instructions for every coding agent. Edit
only that file. `./install` (or `./install sync-agents`) links it to where
Claude Code, Codex, OpenCode and Pi read it; later edits apply without a sync.

## Claude Code settings

Claude Code rewrites `~/.claude/settings.json` itself (model, plugins), so it is
not symlinked. `./install` (or `./install sync-claude`) merges
`claude/settings.json` into it: the tracked keys win, other keys stay. Arrays
such as `permissions.deny` are replaced, not combined.

# install neovim

Either from source or just (swap version):

```bash
wget https://github.com/neovim/neovim/releases/download/v0.11.0/nvim-linux-x86_64.appimage && chmod u+x nvim-linux-x86_64.appimage && sudo rm /usr/local/bin/nvim && sudo mv nvim-linux-x86_64.appimage /usr/local/bin/nvim
```

# other stuff

**install powerline fonts**
https://stackoverflow.com/questions/63148517/how-to-install-powerline-fonts-on-wsl

set to deja vu sans mono

**change dark blue color**
https://superuser.com/questions/1365258/how-to-change-the-dark-blue-in-wsl-to-something-brighter

## sharpkeys to swap capslock and esc
https://github.com/randyrants/sharpkeys/releases

## probably good idea to restart terminal/wsl

## For matplotlib to display in wsl2 without ubuntu gui

[install vcxsrv](https://gist.github.com/KulryCzech/6f11e145d59048637a9d419a66d55896) and follow that thread

and run XLaunch from start menu (and disable access control, disable clipboard, everything else default) and save config in autostart windows folder

## VPN and WSL2
Internet doesn't work in WSL2 when connected to a VPN.  
**Solution**:  
Use Cisco Anyconnect from Windows Store (dont download online and install manually).

## Git config
[follow](https://github.com/GitCredentialManager/git-credential-manager/blob/main/docs/wsl.md#:~:text=git%20config%20%2D%2Dglobal%20credential.helper%20%22/mnt/c/Program%5C%20Files/Git/mingw64/bin/git%2Dcredential%2Dmanager.exe%22)

## Neovim Release Build
clone nvim git [repo](https://github.com/neovim/neovim) (or specific version) [follow](https://github.com/neovim/neovim/wiki/Installing-Neovim#install-from-source).

Check [this](https://github.com/neovim/neovim/wiki/Building-Neovim#building) for making sure we are using the RELEASE version of neovim.

## Copilot not working because of WSL2 internet

[This](https://stackoverflow.com/questions/62314789/no-internet-connection-on-wsl-ubuntu-windows-subsystem-for-linux) fixed it.

## Cursor settings

Im just symlinking the cursor settings (keybindings.json and settings.json) from wsl to windows.
Powershell (with admin rights):

```shell
$wslUser = "mokronos"
$distro = "ubuntu-22.04"
$dot = "\\wsl$\$distro\home\$wslUser\.dotfiles\cursor"

New-Item -ItemType SymbolicLink -Path "$env:APPDATA\Cursor\User\settings.json" -Target "$dot\settings.json"
New-Item -ItemType SymbolicLink -Path "$env:APPDATA\Cursor\User\keybindings.json" -Target "$dot\keybindings.json"
```

## TODO

there is still a lot of weird stuff happening every time i install on new setup which needs to be manually fixed/installed

# Python scripts
## install python scripts
Just makes the scripts executable, path is hardcoded in zshrc.
```shell
for f in *(.); chmod +x $f; done
```
Need to have zsh with extended globbing enabled.
## Info
These are just some random python scripts I made.
This setup makes them nicely organized and they can be used from anywhere like cli programs.
Just need to be careful with names.

## weird stuff

### explorer.exe doesn't open or markdown viewer can't access chrome (over cmd.exe) from wsl

Go to /etc/ and check where the paths are set (search for "games", its in the path) and add :$PATH to the end.
It somehow sets the path there and overwrites the path set by windows when initializing wsl.
Or at least some hidden path, because i cant identify any changes to the path afterwards, like there is no /mnt/c/windows/system32 (where all the windows executables are).
