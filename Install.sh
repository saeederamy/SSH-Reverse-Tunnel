#!/bin/bash

# --- Configuration ---
SERVICE_NAME="ssh-tunnel-pro"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"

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
read -p "Select an option [1-4]: " CHOICE

case $CHOICE in
  1)
    # --- Installation Section ---
    echo -e "\n\033[33m>>> Enter Connection Details\033[0m"
    read -p "Target Windows IP/Domain: " REMOTE_HOST
    read -p "Target SSH Port (Default 22): " REMOTE_SSH_PORT
    REMOTE_SSH_PORT=${REMOTE_SSH_PORT:-22}
    read -p "Target SSH Username: " REMOTE_USER
    read -s -p "Target SSH Password: " REMOTE_PASS
    echo ""
    read -p "Remote Port to Open (on Windows): " REMOTE_PORT
    read -p "Local Port to Forward (on Ubuntu): " LOCAL_PORT

    echo -e "\n\033[33m[+] Installing dependencies...\033[0m"
    apt update -qq > /dev/null
    apt install sshpass autossh -y -qq > /dev/null

    echo -e "\033[33m[+] Creating Systemd Service...\033[0m"
    cat <<EOF > $SERVICE_FILE
[Unit]
Description=Auto SSH Tunnel ($LOCAL_PORT -> $REMOTE_HOST:$REMOTE_PORT)
After=network.target

[Service]
User=root
Type=simple
Restart=always
RestartSec=10s
ExecStart=/usr/bin/sshpass -p '$REMOTE_PASS' /usr/bin/autossh -M 0 \\
    -p $REMOTE_SSH_PORT \\
    -o "StrictHostKeyChecking=no" \\
    -o "ServerAliveInterval 30" \\
    -o "ServerAliveCountMax 3" \\
    -o "ExitOnForwardFailure=yes" \\
    -NR ${REMOTE_PORT}:localhost:${LOCAL_PORT} \\
    ${REMOTE_USER}@${REMOTE_HOST}

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable $SERVICE_NAME
    systemctl restart $SERVICE_NAME

    # Add Cronjob (Restart every 5 minutes)
    echo -e "\033[33m[+] Setting up 5-minute auto-restart cronjob...\033[0m"
    (crontab -l 2>/dev/null | grep -v "$SERVICE_NAME"; echo "*/5 * * * * /usr/bin/systemctl restart $SERVICE_NAME") | crontab -
    
    echo -e "\n\033[32m[SUCCESS] Tunnel installed and active.\033[0m"
    ;;

  2)
    # --- Uninstallation Section ---
    echo -e "\n\033[33m[!] Removing Tunnel and cleaning up...\033[0m"
    
    systemctl stop $SERVICE_NAME 2>/dev/null
    systemctl disable $SERVICE_NAME 2>/dev/null
    
    if [ -f "$SERVICE_FILE" ]; then
        rm "$SERVICE_FILE"
        systemctl daemon-reload
        echo -e "\033[32m[-] Service file removed.\033[0m"
    fi

    # Remove Cronjob
    crontab -l 2>/dev/null | grep -v "$SERVICE_NAME" | crontab -
    echo -e "\033[32m[-] Cronjob removed.\033[0m"

    echo -e "\n\033[31m[!] Tunnel completely uninstalled.\033[0m"
    ;;

  3)
    # --- Status Section ---
    echo -e "\n\033[33m>>> Service Status:\033[0m"
    systemctl status $SERVICE_NAME
    ;;

  4)
    exit 0
    ;;

  *)
    echo -e "\033[31mInvalid option!\033[0m"
    ;;
esac
