#!/bin/bash

# --- Configuration ---
CONFIG_DIR="/etc/ssh-tunnels"
SERVICE_TEMPLATE="/etc/systemd/system/ssh-tunnel@.service"
export LC_ALL=C

# Root check
if [ "$EUID" -ne 0 ]; then 
  echo -e "\033[31mError: Please run as root\033[0m"
  exit 1
fi

# Create config directory if not exists
mkdir -p "$CONFIG_DIR"

# --- Template Creation ---
if [ ! -f "$SERVICE_TEMPLATE" ]; then
    cat <<EOF > "$SERVICE_TEMPLATE"
[Unit]
Description=SSH Reverse Tunnel Instance: %i
After=network.target

[Service]
EnvironmentFile=$CONFIG_DIR/%i.conf
ExecStart=/usr/bin/sshpass -p \${REMOTE_PASS} /usr/bin/autossh -M 0 \\
    -p \${REMOTE_SSH_PORT} \\
    -o "StrictHostKeyChecking=no" \\
    -o "ServerAliveInterval 30" \\
    -o "ServerAliveCountMax 3" \\
    -NR \${REMOTE_PORT}:localhost:\${LOCAL_PORT} \\
    \${REMOTE_USER}@\${REMOTE_HOST}
Restart=always
RestartSec=10s

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
fi

# --- Menu ---
clear
echo -e "\033[36m==========================================\033[0m"
echo -e "\033[36m    MULTI-TUNNEL MANAGER v3.0           \033[0m"
echo -e "\033[36m==========================================\033[0m"
echo -e "1) \033[32mAdd New Tunnel Instance\033[0m"
echo -e "2) \033[31mRemove Specific Tunnel\033[0m"
echo -e "3) \033[33mList & Status of All Tunnels\033[0m"
echo -e "4) Exit"
echo -e "\033[36m------------------------------------------\033[0m"
read -p "Option: " CHOICE

case $CHOICE in
  1)
    read -p "Enter a Unique Name for this Tunnel (e.g., server1): " INSTANCE_NAME
    read -p "Home Server IP (Public IP in speedtest): " REMOTE_HOST
    read -p "Windows or Termux SSH Port (22 or 8022): " REMOTE_SSH_PORT
    REMOTE_SSH_PORT=${REMOTE_SSH_PORT:-22}
    read -p "Home Server Username: " REMOTE_USER
    read -s -p "Home Server Password: " REMOTE_PASS
    echo ""
    read -p "Remote Port to open on Home Server (23 or 8023): " REMOTE_PORT
    read -p "Local Port on Ubuntu : " LOCAL_PORT

    # Save to config file
    cat <<EOF > "$CONFIG_DIR/$INSTANCE_NAME.conf"
REMOTE_HOST=$REMOTE_HOST
REMOTE_SSH_PORT=$REMOTE_SSH_PORT
REMOTE_USER=$REMOTE_USER
REMOTE_PASS=$REMOTE_PASS
REMOTE_PORT=$REMOTE_PORT
LOCAL_PORT=$LOCAL_PORT
EOF

    systemctl enable "ssh-tunnel@$INSTANCE_NAME"
    systemctl restart "ssh-tunnel@$INSTANCE_NAME"
    
    # Add Cron for this specific instance
    (crontab -l 2>/dev/null | grep -v "ssh-tunnel@$INSTANCE_NAME"; echo "*/5 * * * * /usr/bin/systemctl restart ssh-tunnel@$INSTANCE_NAME") | crontab -
    
    echo -e "\033[32m[SUCCESS] Tunnel '$INSTANCE_NAME' is UP!\033[0m"
    ;;

  2)
    echo "Current Tunnels:"
    ls "$CONFIG_DIR" | sed 's/.conf//'
    read -p "Enter Name to Remove: " REMOVE_NAME
    systemctl stop "ssh-tunnel@$REMOVE_NAME"
    systemctl disable "ssh-tunnel@$REMOVE_NAME"
    rm -f "$CONFIG_DIR/$REMOVE_NAME.conf"
    crontab -l 2>/dev/null | grep -v "ssh-tunnel@$REMOVE_NAME" | crontab -
    echo -e "\033[31m[!] Tunnel '$REMOVE_NAME' removed.\033[0m"
    ;;

  3)
    echo -e "\n\033[33m>>> Active Tunnels:\033[0m"
    systemctl list-units "ssh-tunnel@*" --all
    ;;

  4) exit 0 ;;
esac
