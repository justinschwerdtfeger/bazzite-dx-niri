# Back up your Niri directory and seed the current image defaults.
bazzite-dx-niri-reset-config:
    #!/usr/bin/bash
    set -euo pipefail
    [[ -z ${NIRI_CONFIG:-} ]] || { echo "Unset NIRI_CONFIG before resetting."; exit 1; }
    config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
    [[ $config_home = /* ]] || config_home="$HOME/.config"
    if [[ -e "$config_home/niri" || -L "$config_home/niri" ]]; then
        backup=$(mktemp -d "$config_home/niri-backup.XXXXXXXX")
        mv -- "$config_home/niri" "$backup/niri"
        echo "Saved your Niri files in $backup/niri"
    fi
    /usr/libexec/dux-niri-setup
    niri validate --config "$config_home/niri/config.kdl"

# Show session, portal and first-boot status. Inactive backends can be normal.
bazzite-dx-niri-doctor:
    #!/usr/bin/bash
    niri validate
    systemctl --user --no-pager status niri dux-niri-setup dms xdg-desktop-portal \
        xdg-desktop-portal-gtk xdg-desktop-portal-gnome plasma-xdg-desktop-portal-kde
    systemctl --no-pager status bazzite-dx-niri-flatpak-setup.{service,timer}
    if [[ -e /etc/bazzite-dx-niri-flatpak-setup-pending ]]; then
        echo "Initial Flatpak install pending. See journalctl -u bazzite-dx-niri-flatpak-setup"
    else
        echo "No pending Flatpak setup."
    fi

# Follow stable or testing on the installed variant. Reboot to finish.
bazzite-dx-niri-switch-channel $channel:
    #!/usr/bin/bash
    set -euo pipefail
    case "${channel:?}" in
        stable|testing) ;;
        *) echo "Expected stable or testing." >&2; exit 1 ;;
    esac
    image=$(cat /usr/share/bazzite-dx-niri/image)
    sudo bootc switch --enforce-container-sigpolicy --transport registry "$image:$channel"
