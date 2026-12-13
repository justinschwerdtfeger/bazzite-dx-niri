#!/usr/bin/bash
set -euo pipefail
root=${DESTDIR:-}
vendor="$root/usr/share/bazzite-dx-niri/niri"
defaults=/usr/share/doc/niri/default-config.kdl
case "$DESKTOP" in
  gnome) terminal=ptyxis; files=nautilus ;;
  kde)
    terminal=konsole
    files=dolphin
    test -f "$root/etc/xdg/menus/plasma-applications.menu"
    for service in niri dms; do
      dir="$root/usr/lib/systemd/user/$service.service.d"
      install -d "$dir"
      printf '[Service]\nEnvironment=XDG_MENU_PREFIX=plasma-\n' > "$dir/20-kde.conf"
    done
    # Retain the other Niri backends, including GNOME screen sharing.
    portals="$root/usr/share/xdg-desktop-portal/niri-portals.conf"
    grep -qx '\[preferred\]' "$portals"
    install -d "$root/etc/xdg/xdg-desktop-portal"
    sed '/^org\.freedesktop\.impl\.portal\.FileChooser=/d; /^\[preferred\]$/a org.freedesktop.impl.portal.FileChooser=kde;' \
      "$portals" > "$root/etc/xdg/xdg-desktop-portal/niri-portals.conf"
    ;;
  *) exit 1 ;;
esac

# DMS manages input and replaces Waybar. Detect incompatible upstream changes.
grep -qx 'spawn-at-startup "waybar"' "$defaults"
sed -n '/^input {$/,/^}$/p' "$defaults" > "$vendor/dms/input.kdl"
[[ $(grep -cx '}' "$vendor/dms/input.kdl") == 1 ]]
sed -e '/^input {$/,/^}$/d' -e '/^spawn-at-startup "waybar"$/d' \
    -e "s/\\b\\(foot\\|alacritty\\)\\b/$terminal/g; s/\\bnautilus\\b/$files/g" \
    "$defaults" > "$vendor/upstream.kdl"
sed -i "s/@TERMINAL@/$terminal/g; s/@FILES@/$files/g" "$vendor/dms/binds.kdl"
for fragment in colors layout alttab outputs cursor windowrules wpblur; do
  touch "$vendor/dms/$fragment.kdl"
done

# Validate the actual first-login result, including relative DMS includes.
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
NIRI_CONFIG='' XDG_CONFIG_HOME="$stage" "$root/usr/libexec/dux-niri-setup"
if [[ -n $root ]]; then
  sed -i "s|/usr/share/bazzite-dx-niri/|$root&|" "$stage/niri/config.kdl"
fi
niri validate --config "$stage/niri/config.kdl"
