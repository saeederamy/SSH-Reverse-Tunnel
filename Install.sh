#!/bin/bash

# --- تنظیمات پایه ---
SERVICE_NAME="ssh-tunnel-pro"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"

# بررسی دسترسی روت
if [ "$EUID" -ne 0 ]; then 
  echo -e "\033[31mلطفاً اسکریپت را با sudo اجرا کنید!\033[0m"
  exit
fi

clear
echo -e "\033[36m==========================================\033[0m"
echo -e "\033[36m    مدیریت هوشمند تونل معکوس SSH    \033[0m"
echo -e "\033[36m==========================================\033[0m"
echo -e "1) \033[32mنصب و راه‌اندازی تونل جدید\033[0m"
echo -e "2) \033[31mحذف کامل تونل و تنظیمات\033[0m"
echo -e "3) \033[33mمشاهده وضعیت فعلی\033[0m"
echo -e "4) خروج"
echo -e "\033[36m------------------------------------------\033[0m"
read -p "یک گزینه را انتخاب کنید [1-4]: " CHOICE

case $CHOICE in
  1)
    # --- بخش نصب ---
    read -p "IP/Domain ویندوز مقصد: " REMOTE_HOST
    read -p "پورت SSH مقصد (پیش‌فرض 22): " REMOTE_SSH_PORT
    REMOTE_SSH_PORT=${REMOTE_SSH_PORT:-22}
    read -p "نام کاربری ویندوز: " REMOTE_USER
    read -s -p "رمز عبور ویندوز: " REMOTE_PASS
    echo ""
    read -p "پورت هدف در ویندوز (مثلاً 23): " REMOTE_PORT
    read -p "پورت محلی اوبونتو (مثلاً 2053): " LOCAL_PORT

    echo -e "\n\033[33m[+] در حال نصب پیش‌نیازها...\033[0m"
    apt update -qq > /dev/null
    apt install sshpass autossh -y -qq > /dev/null

    echo -e "\033[33m[+] ایجاد سرویس جدید...\033[0m"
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
    -NR ${REMOTE_PORT}:localhost:${LOCAL_PORT} \\
    ${REMOTE_USER}@${REMOTE_HOST}

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable $SERVICE_NAME
    systemctl restart $SERVICE_NAME

    # افزودن کرون‌جاب
    echo -e "\033[33m[+] تنظیم ری‌استارت خودکار (هر 5 دقیقه)...\033[0m"
    (crontab -l 2>/dev/null | grep -v "$SERVICE_NAME"; echo "*/5 * * * * /usr/bin/systemctl restart $SERVICE_NAME") | crontab -
    
    echo -e "\n\033[32m[✓] تونل با موفقیت نصب و فعال شد.\033[0m"
    ;;

  2)
    # --- بخش حذف ---
    echo -e "\n\033[33m[!] در حال حذف تونل...\033[0m"
    
    # توقف و غیرفعال کردن سرویس
    systemctl stop $SERVICE_NAME 2>/dev/null
    systemctl disable $SERVICE_NAME 2>/dev/null
    
    # حذف فایل سرویس
    if [ -f "$SERVICE_FILE" ]; then
        rm "$SERVICE_FILE"
        systemctl daemon-reload
        echo -e "\033[32m[✓] فایل سرویس حذف شد.\033[0m"
    fi

    # حذف کرون‌جاب
    crontab -l 2>/dev/null | grep -v "$SERVICE_NAME" | crontab -
    echo -e "\033[32m[✓] تنظیمات کرون‌جاب پاک شد.\033[0m"

    echo -e "\n\033[31m[!] تمام آثار تونل پاک شد.\033[0m"
    ;;

  3)
    # --- مشاهده وضعیت ---
    systemctl status $SERVICE_NAME
    ;;

  4)
    exit 0
    ;;

  *)
    echo -e "\033[31mگزینه نامعتبر است.\033[0m"
    ;;
esac
