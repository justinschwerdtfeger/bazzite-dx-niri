# bazzite-dx-niri

An unofficial x86_64 spin of [Bazzite DX](https://bazzite.gg/) with [Niri](https://github.com/YaLTeR/niri) and [Dux Shell (DMS)](https://github.com/duxlabs-dev/dux-shell). GNOME or KDE Plasma stays installed alongside Niri so you can pick either session at login.

This is a personal/community image and is not affiliated with Bazzite or Universal Blue.

## Variants

All images publish under `ghcr.io/justinschwerdtfeger/bazzite-dx-niri-<variant>`:

| Image | Upstream base (`ghcr.io/ublue-os`) |
| --- | --- |
| `bazzite-dx-niri-gnome` | `bazzite-dx-gnome:stable-45` |
| `bazzite-dx-niri-gnome-nvidia` | `bazzite-dx-nvidia-gnome:stable-45` |
| `bazzite-dx-niri-kde` | `bazzite-dx:stable-45` |
| `bazzite-dx-niri-kde-nvidia` | `bazzite-dx-nvidia:stable-45` |

Two release channels are published:

- **`stable`** — built from `main` (including daily upstream Bazzite DX & Fedora updates). Recommended for everyday use.
- **`testing`** — built from the `testing` branch when staging repo changes, or mirrored from `main` when `testing` has no unmerged commits.

## Switching from another bootc / Bazzite system

1. Switch to your matching variant (`gnome`, `gnome-nvidia`, `kde`, or `kde-nvidia`) and reboot. This lands the image along with its built-in Cosign public key and signing policy:

```bash
sudo bootc switch ghcr.io/justinschwerdtfeger/bazzite-dx-niri-gnome:stable
```

2. After rebooting, lock all future updates to enforced Cosign signatures (fast, since the image is already on disk) and reboot once more:

```bash
sudo bootc switch --enforce-container-sigpolicy ghcr.io/justinschwerdtfeger/bazzite-dx-niri-gnome:stable
```

You can move between `stable` and `testing` anytime with:

```bash
ujust bazzite-dx-niri-switch-channel testing
ujust bazzite-dx-niri-switch-channel stable
```

## Niri & Dux Shell

Pick **Niri** at the login screen. On first login, `dux-niri-setup` seeds a small `~/.config/niri/config.kdl` that includes:

1. `/usr/share/bazzite-dx-niri/niri/base.kdl` — OS-managed defaults (updated automatically with image upgrades, including floating rules for Bitwarden popups, PiP, polkit prompts, and file dialogs).
2. `~/.config/niri/dms/*.kdl` — writable fragments managed by DMS.
3. `~/.config/niri/local.kdl` — your personal overrides (loaded last).

If you already have a `~/.config/niri/config.kdl`, setup leaves it alone. To reset to the latest image defaults (your old `~/.config/niri` is backed up first):

```bash
ujust bazzite-dx-niri-reset-config
```

See the [Dux Shell docs](https://duxlabs.dev/docs) for default keybindings and shell configuration (`Super+Shift+/` shows the hotkey overlay in Niri). Run `ujust bazzite-dx-niri-doctor` to check Niri, DMS, and portal status. On KDE, enable **Apply Qt Themes** in DMS to sync Qt colors.

## What's included

- **Window manager & shell**: Niri, `xwayland-satellite`, upstream Dux Shell (`dms`), DMS tray startup ordering, Qt theming hooks, and KDE/GNOME portal configuration.
- **Dev & CLI basics**: `c-development` group, `neovim`, `tree-sitter-cli`, `ripgrep`, `fd-find`, `bat`, `iotop`, and Wayland utilities (`wl-clipboard`, `wl-mirror`, `wlsunset`, `brightnessctl`).

## Local checks & builds

```bash
just check              # lint scripts, config files, and keys
just test-niri          # validate first-login Niri config for GNOME and KDE
just build              # build localhost/bazzite-dx-niri-gnome:local
just build kde-nvidia   # build another variant
```

## License

Licensed under [Apache-2.0](LICENSE). Upstream packages keep their own licenses.
