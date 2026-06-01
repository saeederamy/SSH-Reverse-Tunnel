#!/data/data/com.termux/files/usr/bin/bash

# بروزرسانی مخازن و نصب OpenSSH
echo "--- در حال آپدیت و نصب SSH ---"
pkg update -y && pkg upgrade -y
pkg install openssh -y

# دریافت رمز عبور از کاربر
# نکته: چون این اسکریپت معمولاً با «curl ... | bash» اجرا می‌شود، ورودی
# استاندارد به curl وصل است؛ پس باید مستقیماً از ترمینال (/dev/tty) بخوانیم.
echo "--- تنظیم رمز عبور ---"
read -rp "Enter your desired SSH password: " userpass < /dev/tty
while [ -z "$userpass" ]; do
  echo "Password cannot be empty."
  read -rp "Enter your desired SSH password: " userpass < /dev/tty
done
printf '%s\n%s\n' "$userpass" "$userpass" | passwd

# اجرای سرویس SSH
sshd

# استخراج اطلاعات لازم
MYUSER=$(whoami)
# ترماکس به‌صورت پیش‌فرض ifconfig ندارد؛ از ip استفاده می‌کنیم و در صورت نبود،
# به ifconfig برمی‌گردیم.
if command -v ip >/dev/null 2>&1; then
  MYIP=$(ip -4 addr show 2>/dev/null | grep -oE 'inet [0-9.]+' \
         | awk '{print $2}' | grep -v '^127\.' | head -n 1)
elif command -v ifconfig >/dev/null 2>&1; then
  MYIP=$(ifconfig 2>/dev/null | grep "inet " | grep -v "127.0.0.1" \
         | awk '{print $2}' | head -n 1)
fi
[ -z "$MYIP" ] && MYIP="<your-local-ip>"

# نمایش خروجی نهایی
clear
echo "==============================="
echo "   SSH Setup Completed!        "
echo "==============================="
echo "Username: $MYUSER"
echo "Password: $userpass"
echo "IP Address: $MYIP"
echo "Port: 8022"
echo "-------------------------------"
echo "Connect command:"
echo "ssh $MYUSER@$MYIP -p 8022"
echo "==============================="
