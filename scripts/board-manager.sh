#!/usr/bin/env bash
# =============================================================================
# board-manager.sh - Arduino CLI Board Manager
# Usage: ./scripts/board-manager.sh <command> [args]
# =============================================================================
set -euo pipefail

CLI="arduino-cli"

cmd_list() {
    echo "=== Installed Cores ==="
    $CLI core list
}

cmd_search() {
    local query="${1:-}"
    if [ -z "$query" ]; then
        read -rp "Search query: " query
    fi
    echo "=== Searching boards: $query ==="
    $CLI board listall "$query" 2>/dev/null | head -40
}

cmd_listall() {
    echo "=== All Available Boards ==="
    $CLI board listall 2>/dev/null | grep -i "esp32\|bluepad" | head -40
}

cmd_install() {
    local core="${1:-}"
    if [ -z "$core" ]; then
        echo "=== Available ESP32 cores ==="
        echo "  1) esp32:esp32                          (Espressif official)"
        echo "  2) esp32-bluepad32:esp32                 (Bluepad32 fork)"
        read -rp "Enter core FQBN (or number): " core
        case "$core" in
            1) core="esp32:esp32" ;;
            2) core="esp32-bluepad32:esp32" ;;
        esac
    fi
    echo "Installing core: $core"
    $CLI core install "$core"
    echo "Done."
}

cmd_remove() {
    local core="${1:-}"
    if [ -z "$core" ]; then
        echo "=== Installed Cores ==="
        $CLI core list | awk 'NR>1 {printf "  %2d) %s\n", NR-1, $0}'
        read -rp "Number to remove: " n
        core=$($CLI core list | awk 'NR>1 && NR-1=='"$n"' {print $1}')
    fi
    if [ -z "$core" ]; then
        echo "Nothing selected."
        exit 1
    fi
    echo "Removing: $core"
    $CLI core uninstall "$core"
    echo "Done."
}

cmd_update_index() {
    echo "=== Updating board index ==="
    $CLI core update-index
    echo "Done."
}

cmd_update() {
    echo "=== Updating installed cores ==="
    $CLI core upgrade
}

cmd_urls() {
    echo "=== Board Manager URLs ==="
    $CLI config get board_manager.additional_urls
}

cmd_add_url() {
    local url="${1:-}"
    if [ -z "$url" ]; then
        read -rp "URL: " url
    fi
    $CLI config add board_manager.additional_urls "$url"
    echo "Added. Run '$(basename "$0") update-index' to refresh."
}

cmd_remove_url() {
    local url="${1:-}"
    if [ -z "$url" ]; then
        echo "=== Current URLs ==="
        $CLI config get board_manager.additional_urls | nl
        read -rp "Number to remove: " n
        url=$($CLI config get board_manager.additional_urls | sed -n "${n}p")
    fi
    if [ -z "$url" ]; then
        echo "Nothing selected."
        exit 1
    fi
    $CLI config delete board_manager.additional_urls "$url"
    echo "Removed."
}

cmd_detected() {
    echo "=== Detected Boards (serial ports) ==="
    $CLI board list
}

cmd_help() {
    cat <<EOF
Arduino CLI Board Manager

Usage: $(basename "$0") <command> [args]

Commands:
  list               List installed cores
  search <query>     Search boards by name
  listall            List all ESP32/Bluepad32 boards
  install [core]     Install a core (interactive if no arg)
  remove [core]      Remove an installed core
  update-index       Refresh the board index
  update             Upgrade installed cores
  urls               Show board manager URLs
  add-url <url>      Add a board manager URL
  remove-url [url]   Remove a board manager URL
  detected           Show boards detected on serial ports
  help               Show this help

Examples:
  $(basename "$0") search "esp32"
  $(basename "$0") install esp32-bluepad32:esp32
  $(basename "$0") detected
  $(basename "$0") add-url "https://raw.githubusercontent.com/.../package_index.json"
EOF
}

# --- Main --------------------------------------------------------------------
case "${1:-help}" in
    list)           cmd_list ;;
    search)         cmd_search "${2:-}" ;;
    listall)        cmd_listall ;;
    install)        cmd_install "${2:-}" ;;
    remove)         cmd_remove "${2:-}" ;;
    update-index)   cmd_update_index ;;
    update)         cmd_update ;;
    urls)           cmd_urls ;;
    add-url)        cmd_add_url "${2:-}" ;;
    remove-url)     cmd_remove_url "${2:-}" ;;
    detected)       cmd_detected ;;
    help|-h|--help) cmd_help ;;
    *) echo "Unknown command: $1"; cmd_help; exit 1 ;;
esac
