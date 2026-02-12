# 🛡️ SSH Reverse Tunnel 

این اسکریپت به شما کمک می‌کند تا یک تونل معکوس پایدار بین اوبونتو و ویندوز برقرار کنید.

### ✨ ویژگی‌ها
- ✅ نصب خودکار پیش‌نیازها (`autossh`, `sshpass`)
- ✅ ساخت سرویس سیستمی برای پایداری در پس‌زمینه
- ✅ ری‌استارت خودکار سرویس هر ۵ دقیقه با **CronJob**
- ✅ پشتیبانی از پورت‌های سفارشی SSH

### 🛠️ نحوه استفاده
ترمینال اوبونتو را باز کرده و دستور زیر را وارد کنید:
### 🚀 نحوه نصب و اجرا
برای راه اندازی سریع تونل، دستور زیر را در ترمینال اوبونتو کپی و اجرا کنید:

```bash
bash <(curl -Ls https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Install.sh)
```
نسخه دوم برای مالتی سرور

```bash
bash <(curl -Ls https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Installv2.sh)
```
اجرا در Termux
```bash
curl -L https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Install_termux.sh | bash
```
اجرا در ویندوز 
```
iex (irm https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/install-windows-ssh.ps1)
```

 
