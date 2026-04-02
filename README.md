# 🛡️ SSH Reverse Tunnel Pro - Home Server Edition

*[برای مطالعه نسخه فارسی به پایین صفحه مراجعه کنید 🇮🇷](#-نسخه-فارسی)*

This script helps you establish a stable reverse tunnel between an external Ubuntu server and your local Windows PC or Android phone, effectively turning your local device into a powerful Home Server.

### ✨ Features
- ✅ **Auto-Installation:** Automatically installs required dependencies (`autossh`, `sshpass`).
- ✅ **Cost-Effective:** Eliminates the need for an intermediate server (e.g., Iran server) to reduce monthly costs.
- ✅ **Home Server Creation:** Easily turns your local machine or phone into a home server.
- ✅ **Easy to Deploy:** Simple one-liner installation commands.
- ✅ **Background Stability:** Creates a system service to keep the tunnel running in the background.
- ✅ **Multi-Location:** Run as a multi-location setup for home servers.
- ✅ **Auto-Recovery:** Automatically restarts the service every 5 minutes using a **CronJob**.
- ✅ **Custom Ports:** Full support for custom SSH ports.

---

### 1. 🛠 Router Configuration (Port Forwarding)
To allow external traffic from your Ubuntu server to reach your local home device, you must open the following ports in your home router's panel:

1. Log in to your router's admin panel (usually `192.168.1.1`).
2. Navigate to the **Port Forwarding** or **Virtual Server** section.
3. Define the following rules:

| Device | Internal Port | External Port | Protocol |
| :--- | :--- | :--- | :--- |
| **Windows (PC)** | `22`, `23` | `22`, `23` | TCP |
| **Mobile (Termux)** | `8022`, `8023` | `8022`, `8023` | TCP |

**Port Explanations:**
- Port `22`: Used for SSH connection to Windows.
- Port `8022`: Used for SSH connection to Termux on Android.
- Ports `23` and `8023`: Used for establishing the reverse tunnel and routing the main traffic.

---

### 2. 🚀 Installation on Home Server (Windows / Android)

**For Windows:**
Open PowerShell as Administrator (`Run as administrator`) and run the following command:

    Set-ExecutionPolicy Bypass -Scope Process -Force; iex (irm "[https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/main/install-windows-ssh.ps1](https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/main/install-windows-ssh.ps1)")

**For Android (Termux):**
Open the Termux app and run the following command:

    curl -L [https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Install_termux.sh](https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Install_termux.sh) | bash

---

### 3. 🚀 Installation on Ubuntu Server
To quickly set up the tunnel on your external Ubuntu server, run the following command in your terminal:

    bash <(curl -Ls [https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Installv2.sh](https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Installv2.sh))

---

### 4. ⚙️ Execution & Setup Workflow

**For Android Home Server Setup:**
1. Install your proxy panel on the Ubuntu server and create a **TCP configuration**.
2. Edit the configuration on your Android server (V2rayNG): Replace the Ubuntu server's IP with `127.0.0.1`.
3. In the **V2rayNG** app settings, make sure to **Bypass Termux** from the VPN routing.
4. To share the connection across your home network, install the **Every Proxy** app on your phone and enable **HTTP mode**.
5. **Connecting other devices:** On your other devices, open V2rayNG, create a new HTTP configuration, and enter your home server's Local IP (e.g., `192.168.x.x`) with port `8080`.
6. *Note: The VPN on the host Android phone must remain turned ON.*

**For Windows Home Server Setup:**
- You don't need the extra apps like Every Proxy. Simply edit the created V2ray config on your client devices and replace the server IP with your Windows Home Server's Local IP (e.g., `192.168.x.x`).

<br>
<hr>
<br>

# 🇮🇷 نسخه فارسی

# 🛡️ تونل معکوس SSH پرو - مخصوص سرور خانگی

این اسکریپت به شما کمک می‌کند تا یک تونل معکوس پایدار بین سرور اوبونتو خارج و ویندوز یا گوشی موبایل خود در داخل خانه برقرار کنید و دستگاه خود را به یک سرور خانگی قدرتمند تبدیل کنید.

### ✨ ویژگی‌ها
- ✅ نصب خودکار پیش‌نیازها (`autossh`, `sshpass`)
- ✅ حذف سرور واسط (سرور ایران) برای کاهش چشمگیر هزینه‌ها
- ✅ ساخت سرور خانگی با کمترین دردسر
- ✅ اجرای بسیار آسان
- ✅ ساخت سرویس سیستمی برای پایداری همیشگی در پس‌زمینه
- ✅ اجرا به صورت مولتی‌لوکیشن برای سرورهای خانگی
- ✅ ری‌استارت خودکار سرویس هر ۵ دقیقه با کمک **CronJob**
- ✅ پشتیبانی کامل از پورت‌های سفارشی SSH

---

### 1. 🛠 تنظیمات مودم (Port Forwarding)
برای اینکه ترافیک از سرور خارج بتواند به دستگاه شما در داخل شبکه خانه برسد، باید پورت‌های زیر را در پنل مودم خود باز کنید:

1. وارد تنظیمات مودم شوید (معمولاً آدرس `192.168.1.1`).
2. به بخش **Port Forwarding** یا **Virtual Server** بروید.
3. قوانین (Rules) زیر را تعریف کنید:

| دستگاه | پورت داخلی | پورت خارجی | پروتکل |
| :--- | :--- | :--- | :--- |
| **ویندوز (PC)** | `22`, `23` | `22`, `23` | TCP |
| **موبایل (Termux)** | `8022`, `8023` | `8022`, `8023` | TCP |

**راهنمای پورت‌ها:**
- **پورت 22:** برای اتصال SSH به ویندوز.
- **پورت 8022:** برای اتصال SSH به Termux روی گوشی اندروید.
- **پورت‌های 23 و 8023:** برای ایجاد تونل معکوس و انتقال ترافیک اصلی.

---

### 2. 🚀 نحوه نصب و اجرا روی سرور خانگی (ویندوز / اندروید)

**برای ویندوز:**
پاورشل (PowerShell) را با دسترسی ادمین (`Run as administrator`) باز کرده و دستور زیر را اجرا کنید:

    Set-ExecutionPolicy Bypass -Scope Process -Force; iex (irm "[https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/main/install-windows-ssh.ps1](https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/main/install-windows-ssh.ps1)")

**برای اندروید (Termux):**
نرم‌افزار ترماکس (Termux) را در گوشی باز کرده و دستور زیر را اجرا کنید:

    curl -L [https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Install_termux.sh](https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Install_termux.sh) | bash

---

### 3. 🚀 نحوه نصب و اجرا روی سرور Ubuntu
برای راه‌اندازی سریع تونل روی سرور خارج، دستور زیر را در ترمینال اوبونتو کپی و اجرا کنید:

    bash <(curl -Ls [https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Installv2.sh](https://raw.githubusercontent.com/saeederamy/SSH-Reverse-Tunnel/refs/heads/main/Installv2.sh))

---

### 4. ⚙️ آموزش اجرا و اتصال نهایی

**مراحل برای سرور خانگی اندرویدی:**
1. روی سرور اوبونتو پنل خود را نصب کرده و یک کانفیگ **TCP** بسازید.
2. کانفیگ را در گوشی اندروید سرور (در برنامه V2rayNG) ادیت کنید و به جای آی‌پی سرور اوبونتو، آی‌پی `127.0.0.1` را قرار دهید.
3. در تنظیمات نرم‌افزار V2rayNG، حتماً اپلیکیشن **Termux** را بای‌پَس (Bypass) کنید تا ترافیک آن از فیلترشکن عبور نکند.
4. برای اشتراک‌گذاری اینترنت در شبکه خانگی، اپلیکیشن **Every Proxy** را نصب کرده و حالت **HTTP** را فعال کنید.
5. **برای اتصال بقیه دستگاه‌ها:** در نرم‌افزار V2rayNGِ دستگاه‌های کلاینت، یک کانفیگ HTTP بسازید و به جای آی‌پی سرور، **آی‌پی لوکال سرور خانگی** (مثلاً `192.168.1.10`) و پورت `8080` را قرار دهید.
6. *توجه: VPN گوشیِ سرور باید همیشه روشن بماند.*

**مراحل برای سرور خانگی ویندوزی:**
-
-  در ویندوز نیازی به نصب برنامه‌های جانبی (مثل Every Proxy) نیست. صرفاً کانفیگ ساخته شده را در دستگاه‌های دیگر ادیت کرده و به جای آی‌پی سرور، **آی‌پی لوکال سرور خانگی ویندوزی** (مثلاً `192.168.x.x`) را قرار دهید
-  ### 💰 Crypto Donations

You can support me by sending **Litecoin** or **TON** to the following addresses:

| Asset | Wallet Address |
| :--- | :--- |
| **Litecoin (LTC)** | `ltc1qxhuvs6j0suvv50nqjsuujqlr3u4ekfmys2ydps` |
| **TON Network** | `UQAHI_ySJ1HTTCkNxuBB93shfdhdec4LSgsd3iCOAZd5yGmc` |

---

### 🌟 Other Ways to Help
* **Give a Star:** If you can't donate, simply giving this repository a ⭐ **Star** means a lot and helps others find this project.
* **Feedback:** Open an issue if you encounter bugs or have suggestions for improvements.

> **Note:** Please double-check the address before sending. Crypto transactions are irreversible. Thank you for your generosity!

.
