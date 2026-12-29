#!/usr/bin/env bash
# Shared UI primitives, validation, and host helpers for scripts/*.sh.
# Source after setting FLAKE_ROOT. Requires bash; never prompts through Nix.

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  printf 'scripts/common.sh is a shared library; source it from a script.\n' >&2
  exit 2
fi

set -Eeuo pipefail

# ---------------------------------------------------------------------------
# Terminal + global options
# ---------------------------------------------------------------------------
C_RESET='' C_BOLD='' C_DIM='' C_RED='' C_GREEN='' C_YELLOW='' C_BLUE='' C_CYAN=''
UI_TTY=0
UI_UTF8=0

if [[ -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb && -t 2 ]] || [[ ${FORCE_COLOR:-0} == 1 ]]; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_RED=$'\033[1;31m'
  C_GREEN=$'\033[1;32m'
  C_YELLOW=$'\033[1;33m'
  C_BLUE=$'\033[1;34m'
  C_CYAN=$'\033[1;36m'
fi
if [[ -t 0 && -t 2 ]]; then
  UI_TTY=1
fi
if [[ ${LC_ALL:-${LC_CTYPE:-${LANG:-}}} == *[Uu][Tt][Ff]-8* ]] || [[ $(locale charmap 2>/dev/null || true) == UTF-8 ]]; then
  UI_UTF8=1
fi

HAS_FZF=0
if ((UI_TTY)) && command -v fzf >/dev/null 2>&1; then
  HAS_FZF=1
fi

if ((UI_UTF8)); then
  BOX_H='─' BOX_V='│' BOX_TL='┌' BOX_TR='┐' BOX_BL='└' BOX_BR='┘'
  UI_ARROW='→' UI_DOT='·'
else
  BOX_H='-' BOX_V='|' BOX_TL='+' BOX_TR='+' BOX_BL='+' BOX_BR='+'
  UI_ARROW='->' UI_DOT='*'
fi

ASSUME_YES=${ASSUME_YES:-0}
DRY_RUN=${DRY_RUN:-0}
UI_VERBOSE=${VERBOSE:-0}
SUDO=()
MNT_ROOT=${MNT_ROOT:-/mnt}
AGE_KEY_DEST="$MNT_ROOT/persistent/etc/sops/age/keys.txt"

# State shared between disko.sh and install.sh (private per-UID directory).
STATE_DIR="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/nixos-scripts-${UID}"
LAST_DISKO_HOST_FILE="$STATE_DIR/last-disko-host"

# ---------------------------------------------------------------------------
# Status output
# ---------------------------------------------------------------------------
_badge() {
  local color="$1" label="$2"
  shift 2
  printf '%s[%s]%s %s\n' "$color$C_BOLD" "$label" "$C_RESET" "$*" >&2
}
info() { _badge "$C_BLUE" INFO "$*"; }
warn() { _badge "$C_YELLOW" WARN "$*"; }
success() { _badge "$C_GREEN" OK "$*"; }
error() { fail "$@"; }
hint() { printf '      %s%s%s\n' "$C_DIM" "$*" "$C_RESET" >&2; }
muted() { printf '%s%s%s\n' "$C_DIM" "$*" "$C_RESET" >&2; }

fail() {
  local msg="$1"
  shift || true
  _badge "$C_RED" ERR "$msg"
  local line
  for line in "$@"; do
    [[ -n $line ]] && hint "$UI_ARROW $line"
  done
  exit 1
}

abort() {
  warn "${1:-Aborted by user.}"
  exit 130
}

ui_rule() {
  local char="${1:-$BOX_H}" width="${2:-64}" line=''
  printf -v line '%*s' "$width" ''
  printf '%s%s%s\n' "$C_DIM" "${line// /$char}" "$C_RESET" >&2
}

ui_banner() {
  local title="$1" subtitle="${2:-}"
  printf '\n%s%s%s\n' "$C_BOLD$C_CYAN" "$title" "$C_RESET" >&2
  [[ -n $subtitle ]] && muted "$subtitle"
  ui_rule "$BOX_H" 56
}

step() {
  local num="$1" total="$2" title="$3"
  printf '\n%s[%s/%s]%s %s%s%s\n' "$C_BOLD$C_CYAN" "$num" "$total" "$C_RESET" "$C_BOLD" "$title" "$C_RESET" >&2
}

_repeat() {
  local char="$1" count="$2" out=''
  printf -v out '%*s' "$count" ''
  printf '%s' "${out// /$char}"
}

ui_summary() {
  local title="$1"
  shift
  local -a labels=() values=()
  local arg label value width=0 maxval=0 inner i
  for arg in "$@"; do
    label="${arg%%=*}"
    value="${arg#*=}"
    labels+=("$label")
    values+=("$value")
    if ((${#label} > width)); then width=${#label}; fi
    if ((${#value} > maxval)); then maxval=${#value}; fi
  done
  inner=$((width + maxval + 4))
  if ((inner < ${#title} + 4)); then inner=$((${#title} + 4)); fi
  local top_rest bottom
  top_rest="$(_repeat "$BOX_H" $((inner - ${#title} - 3)))"
  printf '%s%s%s %s %s%s%s%s\n' "$C_DIM" "$BOX_TL" "$BOX_H" "$title" "$BOX_H" "$top_rest" "$BOX_TR" "$C_RESET" >&2
  for i in "${!labels[@]}"; do
    local pad=$((maxval - ${#values[$i]}))
    local vpad=''
    ((pad > 0)) && vpad="$(_repeat ' ' "$pad")"
    printf '%s%s%s %s%-*s%s  %s%s %s%s%s\n' \
      "$C_DIM" "$BOX_V" "$C_RESET" \
      "$C_BOLD" "$width" "${labels[$i]}" "$C_RESET" \
      "${values[$i]}" "$vpad" \
      "$C_DIM" "$BOX_V" "$C_RESET" >&2
  done
  bottom="$(_repeat "$BOX_H" "$inner")"
  printf '%s%s%s%s%s\n' "$C_DIM" "$BOX_BL" "$bottom" "$BOX_BR" "$C_RESET" >&2
}

# ---------------------------------------------------------------------------
# Prompts
# ---------------------------------------------------------------------------
_trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

confirm() {
  local question="$1" default="${2:-N}" hint_text="${3:-}" reply suffix
  if ((ASSUME_YES)); then
    info "Auto-confirmed (--yes): $question"
    return 0
  fi
  if [[ $default == [Yy]* ]]; then suffix='[Y/n]'; else suffix='[y/N]'; fi
  if ((UI_TTY == 0)); then
    fail "Confirmation required: $question" "Re-run with --yes for non-interactive execution."
  fi
  [[ -n $hint_text ]] && hint "$hint_text"
  while true; do
    printf '%s%s%s %s ' "$C_BOLD" "$question" "$C_RESET" "$suffix" >&2
    IFS= read -r reply || fail "Input closed while waiting for confirmation." "Re-run with --yes."
    reply="$(_trim "$reply")"
    if [[ -z $reply ]]; then
      [[ $default == [Yy]* ]] && return 0
      return 1
    fi
    case "${reply,,}" in
    y | yes) return 0 ;;
    n | no) return 1 ;;
    *) warn "Please answer y or n." ;;
    esac
  done
}

require_word() {
  local word="$1" question="${2:-}" reply
  if [[ -z $question ]]; then question="Type '$word' to continue:"; fi
  if ((ASSUME_YES)); then
    info "Auto-confirmed (--yes): $question"
    return 0
  fi
  if ((UI_TTY == 0)); then
    fail "Interactive confirmation required." "Re-run with --yes to confirm non-interactively."
  fi
  while true; do
    printf '%s%s%s ' "$C_BOLD" "$question" "$C_RESET" >&2
    IFS= read -r reply || fail "Input closed; nothing was changed."
    reply="$(_trim "$reply")"
    [[ -z $reply ]] && return 1
    [[ $reply == "$word" ]] && return 0
    if [[ ${reply,,} == no || ${reply,,} == n || ${reply,,} == cancel ]]; then return 1; fi
    warn "Type '$word' exactly, or press Enter to cancel."
  done
}

# ask_input VAR PROMPT [DEFAULT] [VALIDATOR]
# VALIDATOR receives the value and may print an error message to stdout on failure.
ask_input() {
  local __var="$1" prompt="$2" default="${3:-}" validator="${4:-}" value msg is_default=0
  while true; do
    if [[ -n $default ]]; then
      printf '%s%s%s %s[%s]%s: ' "$C_BOLD" "$prompt" "$C_RESET" "$C_DIM" "$default" "$C_RESET" >&2
    else
      printf '%s%s%s: ' "$C_BOLD" "$prompt" "$C_RESET" >&2
    fi
    if ! IFS= read -r value; then
      fail "Input closed while reading input." "Provide the value with a flag or re-run interactively."
    fi
    value="$(_trim "$value")"
    is_default=0
    if [[ -z $value ]]; then
      if [[ -n $default ]]; then
        value="$default"
        is_default=1
      fi
    fi
    if [[ -z $value ]]; then
      warn "A value is required."
      ((UI_TTY)) || fail "Missing required input." "Re-run with the appropriate flag or interactively."
      continue
    fi
    if [[ -n $validator ]]; then
      if ! msg="$("$validator" "$value")"; then
        local err_msg="${msg:-Invalid value: $value}"
        warn "$err_msg"
        if ((UI_TTY == 0)) || ((is_default)); then
          if ((is_default)); then
            default=''
            continue
          fi
          fail "$err_msg" "Fix the value and retry."
        fi
        continue
      fi
    fi
    printf -v "$__var" '%s' "$value"
    return 0
  done
}

# ask_secret VAR PROMPT [CONFIRM=1]
ask_secret() {
  local __var="$1" prompt="$2" confirm_it="${3:-1}" secret again
  if ((UI_TTY == 0)); then
    fail "A secret must be entered interactively." "Run this command in an interactive terminal."
  fi
  while true; do
    printf '%s%s%s: ' "$C_BOLD" "$prompt" "$C_RESET" >&2
    IFS= read -rs secret || fail "Input closed while reading secret."
    printf '\n' >&2
    if [[ -z $secret ]]; then
      warn "Value cannot be empty."
      continue
    fi
    if ((confirm_it)); then
      printf '%sConfirm %s%s: ' "$C_BOLD" "$prompt" "$C_RESET" >&2
      IFS= read -rs again || fail "Input closed while reading confirmation."
      printf '\n' >&2
      if [[ $secret != "$again" ]]; then
        warn "Values do not match. Try again."
        continue
      fi
    fi
    printf -v "$__var" '%s' "$secret"
    return 0
  done
}

# ui_select VAR PROMPT DEFAULT ITEM...
# ITEM format: "value" or "value|label". Returns 1 if selection is cancelled.
ui_select() {
  local __var="$1" prompt="$2" default="${3:-}"
  shift 3
  local -a items=("$@") values=() labels=()
  local item value label line selected choice needle i matches found=0
  for item in "${items[@]}"; do
    if [[ $item == *'|'* ]]; then
      value="${item%%|*}"
      label="${item#*|}"
    else
      value="$item"
      label="$item"
    fi
    values+=("$value")
    labels+=("$label")
  done
  if ((${#values[@]} == 0)); then
    fail "No choices available for: $prompt"
  fi
  if [[ -n $default ]]; then
    for value in "${values[@]}"; do
      if [[ $value == "$default" ]]; then
        found=1
        break
      fi
    done
    ((found)) || default=''
  fi
  if ((${#values[@]} == 1)); then
    printf -v "$__var" '%s' "${values[0]}"
    return 0
  fi

  if ((UI_TTY == 0)); then
    if [[ -n $default ]]; then
      printf -v "$__var" '%s' "$default"
      return 0
    fi
    fail "Selection required: $prompt" "Re-run interactively or pass the matching flag (for example --host)."
  fi

  if ((HAS_FZF)); then
    local -a lines=()
    if [[ -n $default ]]; then
      for i in "${!values[@]}"; do
        if [[ ${values[$i]} == "$default" ]]; then
          lines+=("${labels[$i]}$(printf '\t')${values[$i]}$(printf ' [default]')")
        fi
      done
    fi
    for i in "${!values[@]}"; do
      if [[ ${values[$i]} != "$default" ]]; then
        lines+=("${labels[$i]}$(printf '\t')${values[$i]}")
      fi
    done
    if ! selected="$(printf '%s\n' "${lines[@]}" | fzf --delimiter=$'\t' --with-nth=1 --prompt="$prompt > " --height=~40% --reverse --border=rounded --no-info)"; then
      return 1
    fi
    value="${selected#*$'\t'}"
    value="${value% \[default\]}"
    printf -v "$__var" '%s' "$value"
    return 0
  fi

  printf '\n%s%s%s\n' "$C_BOLD" "$prompt" "$C_RESET" >&2
  for i in "${!values[@]}"; do
    local marker=''
    [[ ${values[$i]} == "${default:-__none__}" ]] && marker=" $C_DIM(default)$C_RESET"
    printf '  %s%2d)%s %s%s\n' "$C_CYAN" "$((i + 1))" "$C_RESET" "${labels[$i]}" "$marker" >&2
  done
  if [[ -n $default ]]; then
    hint "Enter = $default $UI_DOT type a number or filter text $UI_DOT Ctrl-C to abort"
  else
    hint "Type a number or filter text $UI_DOT Ctrl-C to abort"
  fi
  while true; do
    printf '%s>%s ' "$C_CYAN" "$C_RESET" >&2
    IFS= read -r choice || fail "Input closed during selection." "Re-run interactively."
    choice="$(_trim "$choice")"
    if [[ -z $choice ]]; then
      if [[ -n $default ]]; then
        printf -v "$__var" '%s' "$default"
        return 0
      fi
      warn "Enter a number or filter text."
      continue
    fi
    if [[ $choice =~ ^[0-9]+$ ]]; then
      if ((choice >= 1 && choice <= ${#values[@]})); then
        printf -v "$__var" '%s' "${values[$((choice - 1))]}"
        return 0
      fi
      warn "Choose a number between 1 and ${#values[@]}."
      continue
    fi
    needle="${choice,,}"
    matches=()
    for i in "${!values[@]}"; do
      if [[ ${labels[$i],,} == *"$needle"* || ${values[$i],,} == *"$needle"* ]]; then
        matches+=("$i")
      fi
    done
    if ((${#matches[@]} == 1)); then
      printf -v "$__var" '%s' "${values[${matches[0]}]}"
      return 0
    fi
    if ((${#matches[@]} == 0)); then
      warn "No match for '$choice'. Try another filter or number."
      continue
    fi
    warn "Multiple matches:"
    for i in "${matches[@]}"; do
      printf '  %s%2d)%s %s\n' "$C_CYAN" "$((i + 1))" "$C_RESET" "${labels[$i]}" >&2
    done
  done
}

# ---------------------------------------------------------------------------
# Validation helpers
# ---------------------------------------------------------------------------
validate_host_name() {
  local v="$1"
  if [[ -z $v ]]; then
    printf 'Host name cannot be empty.'; return 1
  fi
  if [[ ! $v =~ ^[a-zA-Z0-9_-]+$ ]]; then
    printf "Use letters, digits, '-', or '_' only."; return 1
  fi
}

validate_new_host_name() {
  local v="$1" msg
  msg="$(validate_host_name "$v")" || {
    printf '%s' "$msg"; return 1
  }
  if [[ -e "$FLAKE_ROOT/hosts/$v" ]]; then
    printf 'Host directory already exists: hosts/%s' "$v"
    return 1
  fi
}

normalize_device() {
  local dev="$1"
  [[ $dev == /* ]] || dev="/dev/$dev"
  printf '%s' "$dev"
}

validate_device_path() {
  local raw="$1" dev
  [[ -n $raw ]] || {
    printf 'Disk device cannot be empty.'; return 1
  }
  dev="$(normalize_device "$raw")"
  if [[ ! $dev =~ ^/dev/[A-Za-z0-9._+:-]+(/[A-Za-z0-9._+:-]+)*$ ]]; then
    printf "Use a device path such as /dev/nvme0n1 or /dev/sda (got '%s')." "$raw"
    return 1
  fi
}

validate_block_device() {
  local raw="$1" msg dev
  msg="$(validate_device_path "$raw")" || {
    printf '%s' "$msg"; return 1
  }
  dev="$(normalize_device "$raw")"
  if [[ ! -e $dev ]]; then
    printf 'Block device not found: %s' "$dev"; return 1
  fi
  if [[ ! -b $dev ]]; then
    printf 'Not a block device: %s' "$dev"; return 1
  fi
}

validate_optional_file() {
  [[ -z $1 ]] && return 0
  validate_existing_file "$1"
}

validate_existing_file() {
  local path="$1"
  if [[ -z $path ]]; then
    printf 'Path cannot be empty.'; return 1
  fi
  if [[ ! -e $path ]]; then
    printf 'File not found: %s' "$path"; return 1
  fi
  if [[ -d $path ]]; then
    printf 'Expected a file, got a directory: %s' "$path"; return 1
  fi
  if [[ ! -r $path ]]; then
    printf 'File is not readable: %s' "$path"; return 1
  fi
}

require_cmds() {
  local -a missing=()
  local cmd
  for cmd in "$@"; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if ((${#missing[@]} > 0)); then
    fail "Missing required command(s): ${missing[*]}" "Enter the dev shell with 'nix develop' or install the tools, then retry."
  fi
}

require_sudo() {
  if ((EUID == 0)); then
    SUDO=()
    return 0
  fi
  command -v sudo >/dev/null 2>&1 || fail "sudo is required (or run as root)." "Install sudo or run this from a root shell."
  if ((DRY_RUN)); then
    SUDO=(sudo -n)
    if ! sudo -n true 2>/dev/null; then
      warn "sudo authentication will be required for a real run (dry-run skipped the prompt)."
    fi
    return 0
  fi
  if ! sudo -v; then
    fail "sudo authentication failed." "Ensure your user can run sudo, then retry."
  fi
  SUDO=(sudo -n)
}

sudo_refresh() {
  if ((EUID != 0)) && ! sudo -n true 2>/dev/null; then
    require_sudo
  fi
}

root_test() {
  "${SUDO[@]}" test "$@" 2>/dev/null
}

age_key_status() {
  local dest="${1:-$AGE_KEY_DEST}"
  if ! root_test -e "$dest"; then
    printf 'missing'
  elif ! root_test -s "$dest"; then
    printf 'empty'
  elif "${SUDO[@]}" grep -q '^AGE-SECRET-KEY-1' "$dest" 2>/dev/null; then
    printf 'ok'
  else
    printf 'invalid'
  fi
}

# ---------------------------------------------------------------------------
# Temp files, atomic writes, cleanup
# ---------------------------------------------------------------------------
_TEMP_PATHS=()
_CLEANUP_HOOKS=()
_BG_PID=''

cleanup_register() { _CLEANUP_HOOKS+=("$1"); }
track_temp() { _TEMP_PATHS+=("$1"); }

cleanup_untrack() {
  local target="$1" p
  local -a kept=()
  if ((${#_TEMP_PATHS[@]})); then
    for p in "${_TEMP_PATHS[@]}"; do
      [[ $p == "$target" ]] || kept+=("$p")
    done
  fi
  _TEMP_PATHS=("${kept[@]}")
}

make_temp_dir() {
  local __var="$1" base="${2:-nixos-script}" dir
  dir="$(mktemp -d "${TMPDIR:-/tmp}/${base}.XXXXXX")"
  _TEMP_PATHS+=("$dir")
  printf -v "$__var" '%s' "$dir"
}

make_temp_file() {
  local __var="$1" base="${2:-nixos-script}" file
  file="$(mktemp "${TMPDIR:-/tmp}/${base}.XXXXXX")"
  _TEMP_PATHS+=("$file")
  printf -v "$__var" '%s' "$file"
}

make_temp_near() {
  local __var="$1" target="$2" dir base file
  dir="$(dirname -- "$target")"
  base="$(basename -- "$target")"
  file="$(mktemp "$dir/.${base}.XXXXXX")"
  _TEMP_PATHS+=("$file")
  printf -v "$__var" '%s' "$file"
}

# atomic_write_file TARGET [MODE]  (content on stdin)
atomic_write_file() {
  local target="$1" mode="${2:-0644}" tmp
  mkdir -p -- "$(dirname -- "$target")"
  make_temp_near tmp "$target"
  if ! cat >"$tmp"; then
    rm -f -- "$tmp"
    cleanup_untrack "$tmp"
    fail "Failed to write $target."
  fi
  chmod "$mode" "$tmp"
  mv -f -- "$tmp" "$target"
  cleanup_untrack "$tmp"
}

_cleanup_run() {
  local rc=$?
  trap - EXIT
  trap - ERR
  if [[ -n ${_BG_PID:-} ]] && kill -0 "$_BG_PID" 2>/dev/null; then
    kill -TERM "$_BG_PID" 2>/dev/null || true
    wait "$_BG_PID" 2>/dev/null || true
  fi
  _BG_PID=''
  if [[ -t 0 ]]; then stty echo 2>/dev/null || true; fi
  if ((${#_CLEANUP_HOOKS[@]})); then
    local hook
    for hook in "${_CLEANUP_HOOKS[@]}"; do
      [[ -n $hook ]] && "$hook" || true
    done
  fi
  if ((${#_TEMP_PATHS[@]})); then
    local path
    for path in "${_TEMP_PATHS[@]}"; do
      [[ -n $path ]] || continue
      if [[ -d $path ]]; then rm -rf -- "$path" || true; else rm -f -- "$path" || true; fi
    done
  fi
  exit "$rc"
}

_on_error() {
  local rc="$1" line="$2" cmd="$3"
  printf '%s[ERR]%s Unexpected failure (exit %s) at line %s: %s\n' "$C_RED$C_BOLD" "$C_RESET" "$rc" "$line" "$cmd" >&2
  exit "$rc"
}

_on_interrupt() {
  printf '\n' >&2
  exit 130
}

trap _cleanup_run EXIT
trap '_on_error "$?" "$LINENO" "$BASH_COMMAND"' ERR
trap _on_interrupt INT
trap 'exit 143' TERM

# ---------------------------------------------------------------------------
# Nix / config helpers
# ---------------------------------------------------------------------------
nix_eval() {
  nix --extra-experimental-features "nix-command flakes" eval "$@" </dev/null
}

# eval_flake OUTVAR DESCRIPTION [nix eval args...]
eval_flake() {
  local __var="$1" desc="$2"
  shift 2
  local err_file out diag
  make_temp_file err_file
  if ! out="$(nix_eval "$@" 2>"$err_file")"; then
    diag="$(cat -- "$err_file" 2>/dev/null || true)"
    rm -f -- "$err_file"
    cleanup_untrack "$err_file"
    [[ -n $diag ]] && printf '%s\n' "$diag" >&2
    fail "Failed to evaluate $desc." "Run 'just check' (nix flake check --no-build) to inspect configuration errors." "Then retry this command."
  fi
  rm -f -- "$err_file"
  cleanup_untrack "$err_file"
  printf -v "$__var" '%s' "$out"
}

discover_hosts() {
  local flake_ref="${1:-${FLAKE_ROOT:-.}}"
  local json
  eval_flake json "nixosConfigurations from $flake_ref" --json "${flake_ref}#nixosConfigurations" --apply builtins.attrNames
  mapfile -t DISCOVERED_HOSTS < <(jq -r '.[]' <<<"$json" | sort)
  if ((${#DISCOVERED_HOSTS[@]} == 0)); then
    fail "No nixosConfigurations found in $flake_ref." "Add a host under hosts/ and wire it in hosts/<name>/default.nix."
  fi
}

host_in_list() {
  local needle="$1" h
  for h in "${DISCOVERED_HOSTS[@]}"; do
    [[ $h == "$needle" ]] && return 0
  done
  return 1
}

ensure_state_dir() {
  mkdir -p -- "$STATE_DIR"
  chmod 700 -- "$STATE_DIR"
}

read_last_disko_host() {
  local file="$LAST_DISKO_HOST_FILE" host
  if [[ ! -f $file && -f /tmp/.last-disko-host && ! -L /tmp/.last-disko-host ]]; then
    file='/tmp/.last-disko-host'
  fi
  if [[ -f $file && ! -L $file ]]; then
    host="$(head -n 1 -- "$file" | tr -d '[:space:]')"
    if [[ $host =~ ^[a-zA-Z0-9_-]+$ ]]; then printf '%s' "$host"; fi
  fi
}

write_last_disko_host() {
  local host="$1"
  ensure_state_dir
  printf '%s\n' "$host" | atomic_write_file "$LAST_DISKO_HOST_FILE" 0600
  rm -f -- /tmp/.last-disko-host 2>/dev/null || true
}

clear_last_disko_host() {
  rm -f -- "$LAST_DISKO_HOST_FILE" /tmp/.last-disko-host 2>/dev/null || true
}

# choose_host OUTVAR PROMPT [DEFAULT] [FLAKE_REF]
choose_host() {
  local __var="$1" prompt="$2" default="${3:-}" flake_ref="${4:-${FLAKE_ROOT:-.}}" selected
  discover_hosts "$flake_ref"
  if [[ -n $default ]] && ! host_in_list "$default"; then
    default=''
  fi
  ui_select selected "$prompt" "$default" "${DISCOVERED_HOSTS[@]}" || return 1
  printf -v "$__var" '%s' "$selected"
}

# resolve_target_host OUTVAR REQUESTED_HOST PROMPT [USE_LAST_DISKO=0] [ALLOW_HOSTNAME=1] [FLAKE_REF]
resolve_target_host() {
  local __var="$1" req_host="$2" prompt="$3" use_last="${4:-0}" allow_hostname="${5:-1}" flake_ref="${6:-${FLAKE_ROOT:-.}}"
  local default_host='' last_host current selected
  discover_hosts "$flake_ref"
  if [[ -n $req_host ]]; then
    host_in_list "$req_host" || fail "Host '$req_host' not found in flake." "Available hosts: ${DISCOVERED_HOSTS[*]}"
    printf -v "$__var" '%s' "$req_host"
    return 0
  fi
  if ((use_last)); then
    last_host="$(read_last_disko_host)"
    if [[ -n $last_host ]] && host_in_list "$last_host"; then
      default_host="$last_host"
    fi
  fi
  if [[ -z $default_host ]] && ((allow_hostname)); then
    current="$(uname -n)"
    if host_in_list "$current"; then
      default_host="$current"
    fi
  fi
  choose_host selected "$prompt" "$default_host" "$flake_ref" || return 1
  printf -v "$__var" '%s' "$selected"
}

generate_hardware_config() {
  local target_file="$1" root_dir="${2:-$MNT_ROOT}"
  local err_file hw_out diag
  make_temp_file err_file
  if ! hw_out="$("${SUDO[@]}" nixos-generate-config --no-filesystems --show-hardware-config --root "$root_dir" </dev/null 2>"$err_file")"; then
    diag="$(cat -- "$err_file" 2>/dev/null || true)"
    rm -f -- "$err_file"
    cleanup_untrack "$err_file"
    [[ -n $diag ]] && printf '%s\n' "$diag" >&2
    fail "nixos-generate-config failed for $root_dir." "Ensure $root_dir is mounted and readable, then retry." "Manual recovery: sudo nixos-generate-config --no-filesystems --show-hardware-config --root $root_dir > $target_file"
  fi
  rm -f -- "$err_file"
  cleanup_untrack "$err_file"
  [[ -n $hw_out ]] || fail "Generated hardware configuration was empty." "Inspect $root_dir and retry."
  printf '%s\n' "$hw_out" | atomic_write_file "$target_file" 0644
}

git_stage() {
  local root="$1"
  shift
  if command -v git >/dev/null 2>&1 && git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$root" add -- "$@" >/dev/null 2>&1 || warn "Could not stage files with git: $*"
  fi
}

# ---------------------------------------------------------------------------
# Command logging / spinners
# ---------------------------------------------------------------------------
format_cmd() {
  local out=''
  local arg
  for arg in "$@"; do
    printf -v out '%s%q ' "$out" "$arg"
  done
  printf '%s' "${out% }"
}

# run_logged DESCRIPTION COMMAND...
# Runs non-interactively (stdin=/dev/null), hides noise behind a spinner on a
# TTY, preserves the log on failure, and exits with a recovery hint on error.
run_logged() {
  local desc="$1"
  shift
  local log rc=0 pid i spin='|/-_'
  if ((DRY_RUN)); then
    info "Dry-run: $desc"
    hint "$UI_ARROW $(format_cmd "$@")"
    return 0
  fi
  make_temp_file log nixos-script-log
  if ((UI_VERBOSE)); then
    if "$@" </dev/null 2>&1 | tee "$log"; then
      rc=0
    else
      rc=${PIPESTATUS[0]:-1}
    fi
  elif ((UI_TTY)); then
    "$@" </dev/null >"$log" 2>&1 &
    pid=$!
    _BG_PID="$pid"
    i=0
    while kill -0 "$pid" 2>/dev/null; do
      printf '\r%s%s%s %s%s%s' "$C_CYAN" "${spin:i%4:1}" "$C_RESET" "$C_DIM" "$desc" "$C_RESET" >&2
      i=$(((i + 1) % 4))
      sleep 0.1
    done
    if wait "$pid"; then rc=0; else rc=$?; fi
    _BG_PID=''
    printf '\r\033[K' >&2
  else
    if "$@" </dev/null >"$log" 2>&1; then rc=0; else rc=$?; fi
  fi
  if ((rc != 0)); then
    printf '%s[ERR]%s %s failed (exit %s).\n' "$C_RED$C_BOLD" "$C_RESET" "$desc" "$rc" >&2
    if [[ -s $log ]]; then
      printf '%s--- last 80 log lines ---%s\n' "$C_DIM" "$C_RESET" >&2
      tail -n 80 -- "$log" >&2 || true
    fi
    cleanup_untrack "$log"
    fail "$desc failed." "Full log preserved at: $log" "Fix the issue above, then re-run the same command."
  fi
  rm -f -- "$log"
  cleanup_untrack "$log"
  return 0
}
