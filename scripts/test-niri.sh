#!/usr/bin/bash
set -euo pipefail
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
unset NIRI_CONFIG
for desktop in gnome kde; do
  root="$stage/$desktop"
  cp -r system_files "$root"
  # Simulate the KDE menu and install Niri's actual portal defaults.
  mkdir -p "$root/etc/xdg/menus" "$root/usr/share/xdg-desktop-portal"
  touch "$root/etc/xdg/menus/plasma-applications.menu"
  cp /usr/share/xdg-desktop-portal/niri-portals.conf "$root/usr/share/xdg-desktop-portal/"
  DESTDIR="$root" DESKTOP="$desktop" bash build_files/configure-niri.sh
  vendor="$root/usr/share/bazzite-dx-niri/niri"
  if [[ $desktop == kde ]]; then
    terminal=konsole
    files=dolphin
    grep -q 'FileChooser=kde;' "$root/etc/xdg/xdg-desktop-portal/niri-portals.conf"
  else
    terminal=ptyxis
    files=nautilus
  fi
  for file in "$vendor"/{upstream,dms/binds}.kdl; do
    grep -Fq "spawn \"$terminal\"" "$file"
  done
  grep -Fq "spawn \"$files\"" "$vendor/dms/binds.kdl"

  export XDG_CONFIG_HOME="$root/config"
  dir="$XDG_CONFIG_HOME/niri"
  setup="$root/usr/libexec/dux-niri-setup"
  NIRI_CONFIG=/custom/config.kdl "$setup"
  test ! -e "$dir"
  mkdir -p "$dir/dms"
  ln -s missing "$dir/config.kdl"
  "$setup"
  test -L "$dir/config.kdl"
  test ! -e "$dir/dms/input.kdl"
  rm "$dir/config.kdl"
  echo '// keep colors' > "$dir/dms/colors.kdl"
  echo '// personal' > "$dir/local.kdl"
  "$setup"
  cmp "$dir/config.kdl" "$vendor/config.kdl"
  cmp "$dir/dms/input.kdl" "$vendor/dms/input.kdl"
  grep -qx '// keep colors' "$dir/dms/colors.kdl"
  grep -qx '// personal' "$dir/local.kdl"
  echo '// existing' > "$dir/config.kdl"
  rm "$dir/dms/input.kdl"
  "$setup"
  grep -qx '// existing' "$dir/config.kdl"
  test ! -e "$dir/dms/input.kdl"
done
