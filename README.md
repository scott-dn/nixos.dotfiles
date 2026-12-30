# nixos.dotfiles

NixOS 26.11 + KDE Plasma, managed with a flake, home-manager, plasma-manager and nix4nvchad.

| Path                         | Purpose                                                       |
| ---------------------------- | ------------------------------------------------------------- |
| `flake.nix`, `flake.lock`    | Inputs and their pinned commits                               |
| `configuration.nix`          | System: boot, network, users, services                        |
| `home/`                      | User config, one module per tool (`default.nix` imports them) |
| `home/nvchad/`               | NvChad Lua config, copied to `~/.config/nvim` on switch       |
| `hardware-configuration.nix` | Generated for this machine only                               |
| `wallpaper.jpg`              | Desktop wallpaper, set from `home/plasma.nix`                 |

## Before `nixos-rebuild switch`

1. `git add -A` — flakes only see tracked files, untracked ones are ignored silently.
2. `sudo nixos-rebuild dry-build --flake ~/nixos.dotfiles#nixos`

## New machine

1. Install NixOS 26.11 with user `scott-dang`, then clone and regenerate the hardware config.
   The committed one holds this laptop's disk UUIDs and will not boot elsewhere.

```bash
nix-shell -p git --run \
  'git clone https://github.com/scott-dn/nixos.dotfiles ~/nixos.dotfiles'
cd ~/nixos.dotfiles
sudo nixos-generate-config --show-hardware-config > hardware-configuration.nix
```

2. Fix the machine-specific values:

| File                | Value                                  | Notes                                                  |
| ------------------- | -------------------------------------- | ------------------------------------------------------ |
| `configuration.nix` | `networking.hostName`                  | must match `nixosConfigurations.<name>` in `flake.nix` |
| `configuration.nix` | `insertNameservers`                    | drop it unless the local DNS misbehaves                |
| `home/plasma.nix`   | touchpad `name`/`vendorId`/`productId` | wrong values fail silently                             |
| `home/git.nix`      | `signing.key`                          | `gpg --list-secret-keys --keyid-format=long`           |

3. Restore the secrets, which are not in the repo: `gpg --import <key>` and `~/.ssh/git` (chmod 600).
   Without the GPG key every commit fails, since `signByDefault` is on.
4. Build and switch (below), then: `passwd`, launch `nvim` once so lazy.nvim fetches plugins, `fprintd-enroll`.

Renaming the user means changing it in both `configuration.nix` and `flake.nix` — on an existing
account that creates a second empty one instead.

## Apply

```bash
sudo nixos-rebuild switch --flake ~/nixos.dotfiles#nixos
```

Log out and back in afterwards. For Plasma or large updates use `boot` and reboot.

## Update packages

```bash
cd ~/nixos.dotfiles                                     # flake commands run from the repo root
nix flake update                                        # bump every input in flake.lock to its latest commit
sudo nixos-rebuild build --flake .#nixos                # build only, leaves ./result; running system untouched
nix store diff-closures /run/current-system ./result    # list added/removed/upgraded packages vs. the running system
sudo nixos-rebuild switch --flake .#nixos               # activate the new generation and make it the boot default
nvim --headless '+Lazy! sync' +qa                       # update lazy.nvim plugins and regenerate lazy-lock.json, then quit
nix-collect-garbage                                     # delete store paths no generation references (frees disk)
```

GC also runs weekly on its own (`nix.gc` in `configuration.nix`) and prunes system generations to the last 3.

## Upgrade release

Change both URLs in `flake.nix` to the same release (e.g. `nixos-26.11` and `release-26.11`), then update as above.
Never change `system.stateVersion` or `home.stateVersion`.

## Roll back

Pick an older generation at boot, or `sudo nixos-rebuild switch --rollback`. Only the last 3 are kept.

## Neovim

NvChad via nix4nvchad; `flake.nix` imports its module with `starterRepo = ./home/nvchad`.

- Edit `home/nvchad/`, never `~/.config/nvim` — every switch overwrites it. `git add` new files.
- LSP servers and formatters come from `extraPackages` in `home/neovim.nix`, pinned by `flake.lock`.
  Wire them up in `lua/configs/lspconfig.lua` and `lua/configs/formatter.lua`.
- Mason is disabled in `lua/plugins/init.lua`: its prebuilt binaries need `programs.nix-ld`,
  which is deliberately off. Add tools to `extraPackages` instead.
- Plugins are lazy.nvim's, fetched at runtime into `~/.local/share/nvim/lazy`, not by Nix. A switch
  doesn't touch them but resets `~/.config/nvim/lazy-lock.json` to empty, so nothing is pinned.
  After each switch (or `nix flake update`), run `nvim --headless '+Lazy! sync' +qa`
  (or `:Lazy sync` inside nvim) to bring plugins to their latest versions and regenerate the lockfile.
- `programs.neovim` must stay disabled (the module asserts on it).

## Notes

- Panels are recreated from `home/plasma.nix`; edit there, not by hand.
- When home-manager takes over a file that already exists, it renames the original to `*.backup`.
  If a `.backup` is already there, the switch fails; delete the stale one and retry.
- Nix never deletes your data (`~/.gnupg`, `~/.local/share/Steam`, ...). Back up GPG keys separately.
- NixOS and home-manager use different option names (e.g. `programs.git.config` vs `.settings`); check which file a block is in.
