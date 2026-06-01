#!/bin/bash
#
# SSH Reverse Tunnel Manager v2.0 (single-tunnel, password-based)
# Simpler variant of Installv2.sh for a single reverse tunnel.
#

# --- Configuration ---
SERVICE_NAME="ssh-tunnel-pro"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
WRAPPER_FILE="/etc/ssh-tunnels/${SERVICE_NAME}.run.sh"
CONFIG_FILE="/etc/ssh-tunnels/${SERVICE_NAME}.conf"

# Root check
if [ "$EUID" -ne 0 ]; then
  echo -e "\033[31mError: Please run as root (use sudo)\033[0m"
  exit 1
fi

clear
echo -e "\033[36m==========================================\033[0m"
echo -e "\033[36m    SSH REVERSE TUNNEL MANAGER v2.0     \033[0m"
echo -e "\033[36m==========================================\033[0m"
echo -e "1) \033[32mInstall / Setup New Tunnel\033[0m"
echo -e "2) \033[31mUninstall / Remove Tunnel\033[0m"
echo -e "3) \033[33mCheck Tunnel Status\033[0m"
echo -e "4) Exit"
echo -e "\033[36m------------------------------------------\033[0m"
read -rp "Select an option [1-4]: " CHOICE

case $CHOICE in
  1)
    # --- Installation Section ---
    echo -e "\n\033[33m>>> Enter Connection Details\033[0m"
    read -rp "Target Home Server IP/Domain: " REMOTE_HOST
    read -rp "Target SSH Port (Default 22): " REMOTE_SSH_PORT
    REMOTE_SSH_PORT=${REMOTE_SSH_PORT:-22}
    read -rp "Target SSH Username: " REMOTE_USER
    read -rsp "Target SSH Password: " REMOTE_PASS
    echo ""
    read -rp "Port to open on the home device (the tunnel port): " REMOTE_PORT

    echo -e "\n\033[33m[+] Installing dependencies...\033[0m"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq > /dev/null
    apt-get install sshpass autossh -y -qq > /dev/null

    echo -e "\033[33m[+] Creating config and wrapper...\033[0m"
    mkdir -p /etc/ssh-tunnels
    chmod 700 /etc/ssh-tunnels

    # Store the password in a root-only config file rather than embedding it
    # (single-quoting in the unit broke on passwords containing a quote).
    umask 077
    cat > "$CONFIG_FILE" <<EOF
REMOTE_HOST=$REMOTE_HOST
REMOTE_SSH_PORT=$REMOTE_SSH_PORT
REMOTE_USER=$REMOTE_USER
REMOTE_PORT=$REMOTE_PORT
REMOTE_PASS=$REMOTE_PASS
EOF
    chmod 600 "$CONFIG_FILE"

    cat > "$WRAPPER_FILE" <<EOF
#!/bin/bash
set -e
source "$CONFIG_FILE"
exec /usr/bin/sshpass -p "\$REMOTE_PASS" /usr/bin/autossh -M 0 \\
    -p "\$REMOTE_SSH_PORT" \\
    -o PreferredAuthentications=password \\
    -o PubkeyAuthentication=no \\
    -o StrictHostKeyChecking=accept-new \\
    -o ServerAliveInterval=30 \\
    -o ServerAliveCountMax=3 \\
    -o ExitOnForwardFailure=yes \\
    -NR "0.0.0.0:\${REMOTE_PORT}:localhost:\${REMOTE_PORT}" \\
    "\${REMOTE_USER}@\${REMOTE_HOST}"
EOF
    chmod 700 "$WRAPPER_FILE"

    echo -e "\033[33m[+] Creating Systemd Service...\033[0m"
    cat > "$SERVICE_FILE" <<EOF
[Unit]
Description=Auto SSH Reverse Tunnel ($REMOTE_HOST:$REMOTE_PORT)
After=network-online.target
Wants=network-online.target

[Service]
User=root
Type=simple
Restart=always
RestartSec=10s
ExecStart=$WRAPPER_FILE

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable "$SERVICE_NAME" >/dev/null 2>&1
    systemctl restart "$SERVICE_NAME"

    # Remove any legacy 5-minute restart cron from older versions.
    # autossh + systemd Restart=always already handle recovery.
    crontab -l 2>/dev/null | grep -v "$SERVICE_NAME" | crontab - 2>/dev/null

    echo -e "\n\033[32m[SUCCESS] Tunnel installed and active.\033[0m"
    ;;

  2)
    # --- Uninstallation Section ---
    echo -e "\n\033[33m[!] Removing Tunnel and cleaning up...\033[0m"

    systemctl stop "$SERVICE_NAME" 2>/dev/null
    systemctl disable "$SERVICE_NAME" 2>/dev/null

    if [ -f "$SERVICE_FILE" ]; then
        rm -f "$SERVICE_FILE"
        systemctl daemon-reload
        echo -e "\033[32m[-] Service file removed.\033[0m"
    fi
    rm -f "$WRAPPER_FILE" "$CONFIG_FILE"

    # Remove any legacy cronjob.
    crontab -l 2>/dev/null | grep -v "$SERVICE_NAME" | crontab - 2>/dev/null
    echo -e "\033[32m[-] Cleanup done.\033[0m"

    echo -e "\n\033[31m[!] Tunnel completely uninstalled.\033[0m"
    ;;

  3)
    # --- Status Section ---
    echo -e "\n\033[33m>>> Service Status:\033[0m"
    systemctl status "$SERVICE_NAME" --no-pager
    ;;

  4)
    exit 0
    ;;

  *)
    echo -e "\033[31mInvalid option!\033[0m"
    ;;
esac
