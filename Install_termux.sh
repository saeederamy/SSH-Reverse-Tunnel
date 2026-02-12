#!/data/data/com.termux/files/usr/bin/bash

# بروزرسانی مخازن و نصب OpenSSH
echo "--- در حال آپدیت و نصب SSH ---"
pkg update -y && pkg upgrade -y
pkg install openssh -y

# دریافت رمز عبور از کاربر
echo "--- تنظیم رمز عبور ---"
read -p "Enter your desired SSH password: " userpass
echo -e "$userpass\n$userpass" | passwd

# اجرای سرویس SSH
sshd

# استخراج اطلاعات لازم
MYUSER=$(whoami)
MYIP=$(ifconfig | grep "inet " | grep -v "127.0.0.1" | awk '{print $2}' | head -n 1)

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
