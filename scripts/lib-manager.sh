#!/usr/bin/env bash
# =============================================================================
# lib-manager.sh - Arduino CLI Library Manager
# Usage: ./scripts/lib-manager.sh <command> [args]
# =============================================================================
set -euo pipefail

CLI="arduino-cli"

cmd_list() {
    echo "=== Installed Libraries ==="
    $CLI lib list
}

cmd_search() {
    local query="${1:-}"
    if [ -z "$query" ]; then
        read -rp "Search query: " query
    fi
    echo "=== Searching: $query ==="
    $CLI lib search "$query"
}

cmd_install() {
    local name="${1:-}"
    if [ -z "$name" ]; then
        read -rp "Library name (or comma-separated list): " name
    fi
    echo "Installing: $name"
    $CLI lib install "$name"
    echo "Done."
}

cmd_remove() {
    local name="${1:-}"
    if [ -z "$name" ]; then
        echo "=== Installed Libraries ==="
        $CLI lib list | awk 'NR>2 {printf "  %2d) %s\n", NR-2, $1}'
        read -rp "Number to remove (or library name): " name
        # Check if it's a number
        if [[ "$name" =~ ^[0-9]+$ ]]; then
            name=$($CLI lib list | awk 'NR>2 && NR-2=='"$name"' {print $1}')
        fi
    fi
    if [ -z "$name" ]; then
        echo "Nothing selected."
        exit 1
    fi
    echo "Removing: $name"
    $CLI lib uninstall "$name"
    echo "Done."
}

cmd_update() {
    echo "=== Checking for updates ==="
    $CLI lib update --check
}

cmd_update_all() {
    echo "=== Updating all libraries ==="
    $CLI lib update
}

cmd_deps() {
    local name="${1:-}"
    if [ -z "$name" ]; then
        read -rp "Library name: " name
    fi
    echo "=== Dependencies for: $name ==="
    $CLI lib deps "$name" 2>/dev/null || echo "Could not resolve deps."
}

cmd_help() {
    cat <<EOF
Arduino CLI Library Manager

Usage: $(basename "$0") <command> [args]

Commands:
  list                     List installed libraries
  search <query>           Search the Arduino library index
  install <name>           Install a library (supports comma-separated names)
  remove [name|number]     Remove an installed library
  update                   Check for available updates
  update-all               Update all installed libraries
  deps <name>              Show library dependencies
  help                     Show this help

Examples:
  $(basename "$0") search "sensor"
  $(basename "$0") install "DHT sensor library"
  $(basename "$0") install "Servo,Ethernet"
  $(basename "$0") remove 3
EOF
}

# --- Main --------------------------------------------------------------------
case "${1:-help}" in
    list)       cmd_list ;;
    search)     cmd_search "${2:-}" ;;
    install)    cmd_install "${2:-}" ;;
    remove)     cmd_remove "${2:-}" ;;
    update)     cmd_update ;;
    update-all) cmd_update_all ;;
    deps)       cmd_deps "${2:-}" ;;
    help|-h|--help) cmd_help ;;
    *) echo "Unknown command: $1"; cmd_help; exit 1 ;;
esac
