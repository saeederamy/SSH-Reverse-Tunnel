#!/bin/bash

# بررسی دسترسی روت
if [ "$EUID" -ne 0 ]; then 
  echo -e "\033[31mPlease run as root (sudo bash script.sh)\033[0m"
  exit
fi

echo -e "\033[32m=== Auto SSH Tunnel Setup + Auto Restart ===\033[0m"

# --- دریافت اطلاعات ---
read -p "Remote Server IP/Domain: " REMOTE_HOST
read -p "Remote SSH Port (Default 22): " REMOTE_SSH_PORT
REMOTE_SSH_PORT=${REMOTE_SSH_PORT:-22} # اگر خالی زد، پیش‌فرض 22
read -p "Remote SSH Username: " REMOTE_USER
read -s -p "Remote SSH Password: " REMOTE_PASS
echo ""
read -p "Remote Forward Port (Port on Windows to open, e.g., 23): " REMOTE_PORT
read -p "Local Port (X-UI Port, e.g., 2053): " LOCAL_PORT

SERVICE_NAME="ssh-tunnel-pro"

# --- نصب پیش‌نیازها ---
echo -e "\n\033[33m[+] Installing dependencies...\033[0m"
apt update -qq > /dev/null
apt install sshpass autossh -y -qq > /dev/null

# --- ساخت فایل سرویس ---
echo -e "\033[33m[+] Creating Systemd Service...\033[0m"
cat <<EOF > /etc/systemd/system/${SERVICE_NAME}.service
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

# --- فعال‌سازی سرویس ---
systemctl daemon-reload
systemctl enable $SERVICE_NAME
systemctl restart $SERVICE_NAME

# --- افزودن کرون‌جاب (ری‌استارت هر 5 دقیقه) ---
echo -e "\033[33m[+] Adding Cronjob for 5-minute restart...\033[0m"
# حذف جاب‌های قبلی مربوط به این سرویس برای جلوگیری از تکرار
crontab -l 2>/dev/null | grep -v "$SERVICE_NAME" > /tmp/cron_bkp
# افزودن خط جدید
echo "*/5 * * * * /usr/bin/systemctl restart $SERVICE_NAME" >> /tmp/cron_bkp
# نصب کرون جدید
crontab /tmp/cron_bkp
rm /tmp/cron_bkp

echo -e "\n\033[32m[DONE] Tunnel is active and protected by Cronjob!\033[0m"
echo "Check status: systemctl status $SERVICE_NAME"
