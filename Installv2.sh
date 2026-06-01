#!/bin/bash
#
# SSH Reverse Tunnel Manager (Multi-Tunnel) - Home Server Edition
# Professional, menu-driven installer for Ubuntu/Debian.
#
# It builds persistent reverse SSH tunnels from this server back to a home
# device (Windows PC / Android-Termux). A port opened on the home device is
# reverse-forwarded into a local service port on this server.
#

# --- Configuration ---
CONFIG_DIR="/etc/ssh-tunnels"
SERVICE_TEMPLATE="/etc/systemd/system/ssh-tunnel@.service"
SERVICE_PREFIX="ssh-tunnel"
export LC_ALL=C

# --- Colors ---
C_RESET="\033[0m"
C_RED="\033[31m"
C_GREEN="\033[32m"
C_YELLOW="\033[33m"
C_BLUE="\033[34m"
C_CYAN="\033[36m"
C_BOLD="\033[1m"

# --- Output helpers ---
info()  { echo -e "${C_CYAN}[*]${C_RESET} $*"; }
ok()    { echo -e "${C_GREEN}[+]${C_RESET} $*"; }
warn()  { echo -e "${C_YELLOW}[!]${C_RESET} $*"; }
err()   { echo -e "${C_RED}[x]${C_RESET} $*" >&2; }
pause() { echo ""; read -rp "Press Enter to continue..." _; }

# --- Validation helpers ---
valid_name() { [[ "$1" =~ ^[a-zA-Z0-9_-]+$ ]]; }
valid_port() { [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge 1 ] && [ "$1" -le 65535 ]; }

require_root() {
  if [ "$EUID" -ne 0 ]; then
    err "Please run as root (use: sudo bash $0)"
    exit 1
  fi
}

# Read a value into the named variable, looping until non-empty.
# Usage: read_required VARNAME "Prompt"
read_required() {
  local __var="$1" __prompt="$2" __val=""
  while true; do
    read -rp "$__prompt: " __val
    [ -n "$__val" ] && break
    warn "This field cannot be empty."
  done
  printf -v "$__var" '%s' "$__val"
}

# Read a port with a default value, validated.
# Usage: read_port VARNAME "Prompt" DEFAULT
read_port() {
  local __var="$1" __prompt="$2" __default="$3" __val=""
  while true; do
    read -rp "$__prompt [${__default}]: " __val
    __val="${__val:-$__default}"
    if valid_port "$__val"; then
      printf -v "$__var" '%s' "$__val"
      break
    fi
    warn "Invalid port. Enter a number between 1 and 65535."
  done
}

# --- Dependency bootstrap ---
# The whole reason the previous version failed: the systemd unit calls
# autossh/sshpass but they were never installed. Install them up front.
ensure_dependencies() {
  local need=""
  command -v autossh        >/dev/null 2>&1 || need=1
  command -v sshpass        >/dev/null 2>&1 || need=1
  command -v ssh-copy-id    >/dev/null 2>&1 || need=1
  command -v ssh-keygen     >/dev/null 2>&1 || need=1
  if [ -n "$need" ]; then
    info "Installing required packages (autossh, sshpass, openssh-client)..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    if ! apt-get install -y -qq autossh sshpass openssh-client; then
      err "Failed to install dependencies. Check your network/apt configuration."
      exit 1
    fi
    ok "Dependencies installed."
  fi
}

# --- Systemd template ---
# The unit simply runs a per-tunnel wrapper script. This keeps the unit free of
# quoting/auth-mode branching, which is where the original script broke.
ensure_template() {
  if [ ! -f "$SERVICE_TEMPLATE" ]; then
    cat > "$SERVICE_TEMPLATE" <<EOF
[Unit]
Description=SSH Reverse Tunnel Instance: %i
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=$CONFIG_DIR/%i.run.sh
Restart=always
RestartSec=10s

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
  fi
}

# Generate the per-tunnel wrapper script from its .conf file.
# Branches on AUTH_MODE (key|pass) and exposes the port on the home device via
# the 0.0.0.0 bind prefix (requires GatewayPorts=yes on the home device sshd).
write_wrapper() {
  local name="$1"
  local wrapper="$CONFIG_DIR/$name.run.sh"
  cat > "$wrapper" <<EOF
#!/bin/bash
# Auto-generated wrapper for tunnel: $name  (do not edit by hand)
set -e
source "$CONFIG_DIR/$name.conf"

SSH_OPTS=(
  -p "\$REMOTE_SSH_PORT"
  -o StrictHostKeyChecking=accept-new
  -o ServerAliveInterval=30
  -o ServerAliveCountMax=3
  -o ExitOnForwardFailure=yes
)

FORWARD="0.0.0.0:\${REMOTE_PORT}:localhost:\${REMOTE_PORT}"

if [ "\$AUTH_MODE" = "key" ]; then
  exec /usr/bin/autossh -M 0 -i "\$KEY_FILE" \\
    -o BatchMode=yes \\
    "\${SSH_OPTS[@]}" \\
    -NR "\$FORWARD" "\${REMOTE_USER}@\${REMOTE_HOST}"
else
  exec /usr/bin/sshpass -p "\$REMOTE_PASS" /usr/bin/autossh -M 0 \\
    -o PreferredAuthentications=password \\
    -o PubkeyAuthentication=no \\
    "\${SSH_OPTS[@]}" \\
    -NR "\$FORWARD" "\${REMOTE_USER}@\${REMOTE_HOST}"
fi
EOF
  chmod 700 "$wrapper"
}

# --- Tunnel listing helpers ---
list_tunnel_names() {
  [ -d "$CONFIG_DIR" ] || return 0
  local f
  for f in "$CONFIG_DIR"/*.conf; do
    [ -e "$f" ] || continue
    basename "$f" .conf
  done
}

have_tunnels() {
  [ -n "$(list_tunnel_names)" ]
}

# Print a numbered list of tunnels and read a selection into the named var.
# Returns 1 if there are no tunnels.
pick_tunnel() {
  local __var="$1" prompt="${2:-Select a tunnel}"
  local names=() n
  while IFS= read -r n; do names+=("$n"); done < <(list_tunnel_names)
  if [ "${#names[@]}" -eq 0 ]; then
    warn "No tunnels configured yet."
    return 1
  fi
  echo ""
  local i
  for i in "${!names[@]}"; do
    printf "  %d) %s\n" "$((i + 1))" "${names[$i]}"
  done
  echo ""
  local sel
  while true; do
    read -rp "$prompt [1-${#names[@]}]: " sel
    if [[ "$sel" =~ ^[0-9]+$ ]] && [ "$sel" -ge 1 ] && [ "$sel" -le "${#names[@]}" ]; then
      printf -v "$__var" '%s' "${names[$((sel - 1))]}"
      return 0
    fi
    warn "Invalid selection."
  done
}

# --- Actions ---
add_tunnel() {
  echo ""
  echo -e "${C_BOLD}>>> Add New Tunnel${C_RESET}"

  local INSTANCE_NAME
  while true; do
    read_required INSTANCE_NAME "Unique name for this tunnel (e.g. server1)"
    if ! valid_name "$INSTANCE_NAME"; then
      warn "Use only letters, numbers, '-' and '_'."
      continue
    fi
    if [ -f "$CONFIG_DIR/$INSTANCE_NAME.conf" ]; then
      warn "A tunnel named '$INSTANCE_NAME' already exists. Choose another name."
      continue
    fi
    break
  done

  local REMOTE_HOST REMOTE_SSH_PORT REMOTE_USER REMOTE_PORT
  read_required REMOTE_HOST    "Home server public IP / domain"
  read_port     REMOTE_SSH_PORT "Home device SSH port (22=Windows, 8022=Termux)" 22
  read_required REMOTE_USER    "Home server username"
  read_port     REMOTE_PORT    "Port to open on the home device (the tunnel port)" 23

  echo ""
  echo "Authentication method:"
  echo "  1) SSH key  (recommended - more stable, no stored password)"
  echo "  2) Password (stored locally, root-only)"
  local AUTH_CHOICE AUTH_MODE KEY_FILE="" REMOTE_PASS=""
  while true; do
    read -rp "Choose [1-2]: " AUTH_CHOICE
    case "$AUTH_CHOICE" in
      1) AUTH_MODE="key";  break ;;
      2) AUTH_MODE="pass"; break ;;
      *) warn "Enter 1 or 2." ;;
    esac
  done

  if [ "$AUTH_MODE" = "key" ]; then
    KEY_FILE="$CONFIG_DIR/$INSTANCE_NAME.key"
    if [ ! -f "$KEY_FILE" ]; then
      info "Generating SSH key for this tunnel..."
      ssh-keygen -t ed25519 -N "" -f "$KEY_FILE" -C "ssh-tunnel-$INSTANCE_NAME" >/dev/null
      chmod 600 "$KEY_FILE"
    fi
    info "Copying the public key to the home device (one-time password needed)."
    local ONE_TIME_PASS
    read -rsp "Home server password (used once, not stored): " ONE_TIME_PASS
    echo ""
    if sshpass -p "$ONE_TIME_PASS" ssh-copy-id -i "$KEY_FILE.pub" \
         -p "$REMOTE_SSH_PORT" \
         -o StrictHostKeyChecking=accept-new \
         "${REMOTE_USER}@${REMOTE_HOST}" >/dev/null 2>&1; then
      ok "Public key installed on the home device."
    else
      warn "Could not copy the key automatically. The tunnel will still be"
      warn "configured, but you must add this public key to the home device's"
      warn "authorized_keys manually:"
      echo ""
      cat "$KEY_FILE.pub"
      echo ""
    fi
  else
    read -rsp "Home server password: " REMOTE_PASS
    echo ""
    while [ -z "$REMOTE_PASS" ]; do
      warn "Password cannot be empty."
      read -rsp "Home server password: " REMOTE_PASS
      echo ""
    done
  fi

  # Save config (root-only).
  umask 077
  cat > "$CONFIG_DIR/$INSTANCE_NAME.conf" <<EOF
AUTH_MODE=$AUTH_MODE
REMOTE_HOST=$REMOTE_HOST
REMOTE_SSH_PORT=$REMOTE_SSH_PORT
REMOTE_USER=$REMOTE_USER
REMOTE_PORT=$REMOTE_PORT
KEY_FILE=$KEY_FILE
REMOTE_PASS=$REMOTE_PASS
EOF
  chmod 600 "$CONFIG_DIR/$INSTANCE_NAME.conf"

  write_wrapper "$INSTANCE_NAME"

  # Migration: drop any legacy 5-minute restart cron from older versions.
  if crontab -l 2>/dev/null | grep -q "ssh-tunnel@$INSTANCE_NAME"; then
    crontab -l 2>/dev/null | grep -v "ssh-tunnel@$INSTANCE_NAME" | crontab -
  fi

  systemctl daemon-reload
  systemctl enable --now "${SERVICE_PREFIX}@$INSTANCE_NAME" >/dev/null 2>&1
  systemctl restart "${SERVICE_PREFIX}@$INSTANCE_NAME"

  echo ""
  sleep 1
  if systemctl is-active --quiet "${SERVICE_PREFIX}@$INSTANCE_NAME"; then
    ok "Tunnel '$INSTANCE_NAME' is UP."
  else
    warn "Tunnel '$INSTANCE_NAME' was created but is not active yet."
    warn "Check logs with menu option 3 (it may need a few seconds)."
  fi
  echo ""
  echo -e "  On the home device, port ${C_BOLD}${REMOTE_PORT}${C_RESET} now maps to"
  echo -e "  ${C_BOLD}localhost:${REMOTE_PORT}${C_RESET} on this server."
  echo -e "  ${C_YELLOW}Note:${C_RESET} the home device's sshd needs ${C_BOLD}GatewayPorts yes${C_RESET}"
  echo -e "  for the port to be reachable from your LAN/WAN (set by the Windows/Termux setup)."
}

list_tunnels() {
  echo ""
  echo -e "${C_BOLD}>>> Configured Tunnels${C_RESET}"
  if ! have_tunnels; then
    warn "No tunnels configured yet."
    return
  fi
  printf "\n  %-18s %-12s %-22s %s\n" "NAME" "STATUS" "HOME DEVICE" "PORT"
  echo "  --------------------------------------------------------------------"
  local name status
  while IFS= read -r name; do
    # shellcheck disable=SC1090
    ( source "$CONFIG_DIR/$name.conf"
      if systemctl is-active --quiet "${SERVICE_PREFIX}@$name"; then
        status="${C_GREEN}running${C_RESET}"
      else
        status="${C_RED}stopped${C_RESET}"
      fi
      printf "  %-18s ${status}        %-22s %s\n" \
        "$name" "${REMOTE_USER}@${REMOTE_HOST}" "${REMOTE_PORT}"
    )
  done < <(list_tunnel_names)
  echo ""
}

show_details() {
  local name
  pick_tunnel name "Select tunnel to inspect" || return
  echo ""
  echo -e "${C_BOLD}>>> Status of '$name'${C_RESET}"
  systemctl status "${SERVICE_PREFIX}@$name" --no-pager -l || true
  echo ""
  echo -e "${C_BOLD}>>> Recent logs${C_RESET}"
  journalctl -u "${SERVICE_PREFIX}@$name" -n 20 --no-pager 2>/dev/null || \
    warn "journalctl not available."
}

restart_tunnel() {
  local name
  pick_tunnel name "Select tunnel to restart" || return
  systemctl restart "${SERVICE_PREFIX}@$name"
  ok "Restarted '$name'."
}

toggle_tunnel() {
  local name
  pick_tunnel name "Select tunnel to start/stop" || return
  if systemctl is-active --quiet "${SERVICE_PREFIX}@$name"; then
    systemctl stop "${SERVICE_PREFIX}@$name"
    warn "Stopped '$name'."
  else
    systemctl start "${SERVICE_PREFIX}@$name"
    ok "Started '$name'."
  fi
}

remove_tunnel() {
  local name
  pick_tunnel name "Select tunnel to remove" || return
  read -rp "Really remove '$name'? [y/N]: " confirm
  case "$confirm" in
    y|Y) ;;
    *) info "Cancelled."; return ;;
  esac
  systemctl disable --now "${SERVICE_PREFIX}@$name" >/dev/null 2>&1
  rm -f "$CONFIG_DIR/$name.conf" "$CONFIG_DIR/$name.run.sh" \
        "$CONFIG_DIR/$name.key" "$CONFIG_DIR/$name.key.pub"
  crontab -l 2>/dev/null | grep -v "ssh-tunnel@$name" | crontab - 2>/dev/null
  systemctl daemon-reload
  ok "Tunnel '$name' removed."
}

test_connection() {
  local name
  pick_tunnel name "Select tunnel to test" || return
  # shellcheck disable=SC1090
  source "$CONFIG_DIR/$name.conf"
  info "Testing SSH connection to ${REMOTE_USER}@${REMOTE_HOST}:${REMOTE_SSH_PORT}..."
  local rc
  if [ "$AUTH_MODE" = "key" ]; then
    ssh -i "$KEY_FILE" -p "$REMOTE_SSH_PORT" -o BatchMode=yes \
        -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new \
        "${REMOTE_USER}@${REMOTE_HOST}" "echo OK" 2>&1
    rc=$?
  else
    sshpass -p "$REMOTE_PASS" ssh -p "$REMOTE_SSH_PORT" \
        -o PreferredAuthentications=password -o PubkeyAuthentication=no \
        -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new \
        "${REMOTE_USER}@${REMOTE_HOST}" "echo OK" 2>&1
    rc=$?
  fi
  if [ "$rc" -eq 0 ]; then
    ok "Connection succeeded."
  else
    err "Connection failed (exit $rc). Check host, port, credentials, and that"
    err "the home device's sshd is reachable (port-forwarding on the router)."
  fi
}

print_menu() {
  clear
  echo -e "${C_CYAN}==========================================${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}     SSH REVERSE TUNNEL MANAGER v3.0      ${C_RESET}"
  echo -e "${C_CYAN}==========================================${C_RESET}"
  echo -e "  1) ${C_GREEN}Add new tunnel${C_RESET}"
  echo -e "  2) ${C_BLUE}List tunnels & status${C_RESET}"
  echo -e "  3) ${C_BLUE}Tunnel details / logs${C_RESET}"
  echo -e "  4) ${C_YELLOW}Restart a tunnel${C_RESET}"
  echo -e "  5) ${C_YELLOW}Start / Stop a tunnel${C_RESET}"
  echo -e "  6) ${C_RED}Remove a tunnel${C_RESET}"
  echo -e "  7) ${C_CYAN}Test a tunnel's connection${C_RESET}"
  echo -e "  0) Exit"
  echo -e "${C_CYAN}------------------------------------------${C_RESET}"
}

# --- Main ---
require_root
mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"
ensure_dependencies
ensure_template

while true; do
  print_menu
  read -rp "Option: " CHOICE
  case "$CHOICE" in
    1) add_tunnel    ; pause ;;
    2) list_tunnels  ; pause ;;
    3) show_details  ; pause ;;
    4) restart_tunnel; pause ;;
    5) toggle_tunnel ; pause ;;
    6) remove_tunnel ; pause ;;
    7) test_connection; pause ;;
    0) echo "Bye."; exit 0 ;;
    *) warn "Invalid option."; sleep 1 ;;
  esac
done
