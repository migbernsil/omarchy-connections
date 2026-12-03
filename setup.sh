#!/bin/bash
# Optional desktop integration for the Connections plugin (miguel.connections).
#
# Omarchy plugins can't declare keybindings, menu entries or window rules, so
# this script adds them to your own config files, and removes them again:
#
#   ~/.config/hypr/bindings.lua                   keybinding (SUPER + CTRL + ALT + N)
#   ~/.config/hypr/hyprland.lua                   window rule (floating, centred, 680x820 or less on small screens)
#   ~/.config/omarchy/extensions/omarchy-menu.jsonc  "Connections" under Setup > Network
#
# Usage:
#   setup.sh install [--key "SUPER + CTRL + ALT + N"]
#   setup.sh remove
#   setup.sh status
#
# Every line it adds carries the marker "miguel.connections:setup", so remove
# only touches what install added. Each file is backed up (<file>.bak.<epoch>)
# before it is changed. Lines you wrote yourself are detected and left alone.

set -euo pipefail

ID="miguel.connections"
MARK="$ID:setup"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
BINDINGS="$CONFIG/hypr/bindings.lua"
HYPRLAND="$CONFIG/hypr/hyprland.lua"
MENU="$CONFIG/omarchy/extensions/omarchy-menu.jsonc"
KEY="SUPER + CTRL + ALT + N"

BIND_LINE() { printf 'o.bind("%s", "Connections", { panel = "%s" }) -- %s\n' "$KEY" "$ID" "$MARK"; }
# 680x820, smaller on screens that can't fit it (leaving room for the bar).
RULE_LINE='o.window({ class = "^org.quickshell$", title = "^Connections$" }, { float = true, center = true, size = "min(680,monitor_w*0.9) min(820,monitor_h*0.85)" }) -- '"$MARK"
# The menu reads JSONC but only skips whole-line comments, so its marker goes on
# its own line, right above the entry.
MENU_MARK="  // Connections panel ($MARK)"
MENU_LINE='  "setup.network.connections": {"icon":"󰛳","label":"Connections","aliases":["connections"],"action":"omarchy-shell shell summon '"$ID"'"},'

say() { printf '%s\n' "$*"; }
# <file>.bak.<epoch>, with a counter if a backup from the same second exists.
backup() {
  [[ -f $1 ]] || return 0
  local stamp dest n=1
  stamp=$(date +%s)
  dest="$1.bak.$stamp"
  while [[ -e $dest ]]; do dest="$1.bak.$stamp.$n"; n=$((n + 1)); done
  cp -p -- "$1" "$dest"
}

# Temporary files are removed even if the script stops halfway.
TMPS=()
cleanup() { ((${#TMPS[@]})) && rm -f -- "${TMPS[@]}"; return 0; }
trap cleanup EXIT
# Sets TMP to a new temporary file beside $1 (not via $(...), which would lose TMPS).
tmpfile() { TMP=$(mktemp "$1.tmp.XXXXXX"); TMPS+=("$TMP"); }

# Writes new content over a file in place (keeps its owner, mode and links).
replace_with() { cat -- "$2" >"$1"; }

# Already configured, by this script or by hand?
has_bind() { [[ -f $BINDINGS ]] && grep -qE "panel *= *\"$ID\"" "$BINDINGS"; }
has_rule() { [[ -f $HYPRLAND ]] && grep -qE 'title *= *"\^Connections\$"' "$HYPRLAND"; }
has_menu() { [[ -f $MENU ]] && grep -q "\"setup.network.connections\"" "$MENU"; }

# Splits KEY into a modifier mask (as hyprctl reports it) and one key. Only
# letters, digits, "_", "+" and spaces are accepted, so the value can't break
# out of the Lua string it is written into.
KEY_MODS=0 KEY_NAME=""
parse_key() {
  local part parts
  [[ $KEY =~ ^[A-Za-z0-9_+\ ]+$ ]] || { say "Invalid key: $KEY"; exit 2; }
  IFS='+' read -ra parts <<<"$KEY"
  for part in "${parts[@]}"; do
    part=$(tr -d ' ' <<<"$part" | tr '[:lower:]' '[:upper:]')
    case "$part" in
      "") ;;
      SUPER|WIN|MOD4) KEY_MODS=$((KEY_MODS | 64)) ;;
      CTRL|CONTROL) KEY_MODS=$((KEY_MODS | 4)) ;;
      ALT|MOD1) KEY_MODS=$((KEY_MODS | 8)) ;;
      SHIFT) KEY_MODS=$((KEY_MODS | 1)) ;;
      *) [[ -z $KEY_NAME ]] || { say "Invalid key: $KEY (more than one key)"; exit 2; }; KEY_NAME=$part ;;
    esac
  done
  [[ -n $KEY_NAME ]] || { say "Invalid key: $KEY (no key besides the modifiers)"; exit 2; }
}

# Is the key combination already bound in the running Hyprland? Without
# hyprctl there's no way to tell, so it counts as free.
key_taken() {
  command -v hyprctl >/dev/null && command -v jq >/dev/null || return 1
  hyprctl binds -j 2>/dev/null | jq -e --argjson m "$KEY_MODS" --arg k "$KEY_NAME" \
    'any(.[]; .modmask == $m and (.key | ascii_upcase) == $k)' >/dev/null
}

install() {
  parse_key
  if has_bind; then
    say "Keybinding: already set in $BINDINGS"
  elif [[ ! -f $BINDINGS ]]; then
    say "Keybinding: skipped, $BINDINGS not found"
  elif key_taken; then
    say "Keybinding: skipped, $KEY is already in use. Pick another with --key \"SUPER + ...\""
  else
    backup "$BINDINGS"
    BIND_LINE >>"$BINDINGS"
    say "Keybinding: $KEY added to $BINDINGS"
  fi

  if [[ -f $HYPRLAND ]] && grep -qF "$MARK" "$HYPRLAND" && ! grep -qxF "$RULE_LINE" "$HYPRLAND"; then
    # Rule added by an older version of this script: brought up to date.
    backup "$HYPRLAND"
    local tmp
    tmpfile "$HYPRLAND"; tmp=$TMP
    awk -v mark="$MARK" -v line="$RULE_LINE" 'index($0, mark) && /title *= *"\^Connections\$"/ { print line; next } { print }' "$HYPRLAND" >"$tmp"
    replace_with "$HYPRLAND" "$tmp"
    say "Window rule: updated in $HYPRLAND"
  elif has_rule; then
    say "Window rule: already set in $HYPRLAND"
  elif [[ ! -f $HYPRLAND ]]; then
    say "Window rule: skipped, $HYPRLAND not found"
  else
    backup "$HYPRLAND"
    printf '%s\n' "$RULE_LINE" >>"$HYPRLAND"
    say "Window rule: added to $HYPRLAND"
  fi

  if has_menu; then
    say "Menu: already set in $MENU"
  else
    mkdir -p "$(dirname "$MENU")"
    if [[ ! -f $MENU ]]; then
      printf '{\n%s\n%s\n}\n' "$MENU_MARK" "$MENU_LINE" >"$MENU"
    elif ! grep -qvE '^[[:space:]]*(//.*|\{[[:space:]]*\})?[[:space:]]*$' "$MENU"; then
      # Only comments, or an empty "{}" on one line: write a fresh object, keeping the comments.
      backup "$MENU"
      local tmp
      tmpfile "$MENU"; tmp=$TMP
      { grep -E '^[[:space:]]*(//.*)?$' "$MENU" || true; printf '{\n%s\n%s\n}\n' "$MENU_MARK" "$MENU_LINE"; } >"$tmp"
      replace_with "$MENU" "$tmp"
    elif grep -qE '^[[:space:]]*}[[:space:]]*$' "$MENU"; then
      backup "$MENU"
      # Insert before the last closing brace; JSONC allows the trailing comma.
      local last prev tmp
      last=$(grep -nE '^[[:space:]]*}[[:space:]]*$' "$MENU" | tail -1 | cut -d: -f1)
      # The last entry before the brace (skipping blank and comment lines) may
      # lack a trailing comma: add one, unless it is the opening brace.
      prev=$(head -n $((last - 1)) "$MENU" | grep -nvE '^[[:space:]]*(//.*)?$' | tail -1 | cut -d: -f1)
      tmpfile "$MENU"; tmp=$TMP
      awk -v p="${prev:-0}" -v n="$last" -v m="$MENU_MARK" -v e="$MENU_LINE" '
        NR == p && $0 !~ /[,{][[:space:]]*$/ { sub(/[[:space:]]*$/, ",") }
        NR == n { print m; print e }
        { print }' "$MENU" >"$tmp"
      replace_with "$MENU" "$tmp"
    else
      say "Menu: skipped, couldn't find the closing brace in $MENU"
      return 0
    fi
    say "Menu: \"Connections\" added under Setup > Network"
  fi

  reload
}

remove() {
  local f tmp changed=0
  for f in "$BINDINGS" "$HYPRLAND" "$MENU"; do
    [[ -f $f ]] && grep -qF "$MARK" "$f" || continue
    backup "$f"
    # Drop marked lines. In the menu the marker is a comment line, and the entry
    # it labels is the next non-blank line (dropped only if it is ours). The exact
    # entry line install wrote is dropped too, wherever it ended up.
    tmpfile "$f"; tmp=$TMP
    awk -v mark="$MARK" -v entry="$MENU_LINE" '
      function trim(x) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", x); return x }
      trim($0) == trim(entry) { next }
      skip && /^[[:space:]]*$/ { held = held $0 "\n"; next }
      skip { skip = 0; if (index($0, "\"setup.network.connections\"")) { held = ""; next } printf "%s", held; held = "" }
      index($0, mark) { skip = 1; next }
      { print }
      END { printf "%s", held }' "$f" >"$tmp"
    replace_with "$f" "$tmp"
    say "Removed from $f"
    changed=1
  done
  (( changed )) || say "Nothing to remove (only lines added by this script are removed)."
  (( changed )) && reload
  return 0
}

status() {
  has_bind && say "Keybinding:  set" || say "Keybinding:  not set"
  has_rule && say "Window rule: set" || say "Window rule: not set"
  has_menu && say "Menu entry:  set" || say "Menu entry:  not set"
}

reload() {
  command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1 || true
}

cmd="${1:-}"
shift || true
while (( $# > 0 )); do
  case "$1" in
    --key) KEY="${2:?--key needs a value}"; shift 2 ;;
    *) say "Unknown option: $1"; exit 2 ;;
  esac
done

case "$cmd" in
  install) install ;;
  remove) remove ;;
  status) status ;;
  *) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
