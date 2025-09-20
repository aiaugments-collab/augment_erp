# Augment ERP - Automated Installation Scripts

This repository contains automated installation scripts for deploying ERPNext v15 with Augment branding on Ubuntu 22.04 LTS servers.

## 🚀 Quick Start

### Prerequisites
- Ubuntu 22.04 LTS server
- Root access via SSH
- Minimum 2 CPU cores, 4GB RAM, 20GB disk space
- Domain name (optional, can be configured later)

### Installation Steps

1. **Download the installation script:**
   ```bash
   wget https://raw.githubusercontent.com/your-repo/augment-erp-installer/main/augment_erp_installer.sh
   chmod +x augment_erp_installer.sh
   ```

2. **Run the installation:**
   ```bash
   sudo ./augment_erp_installer.sh
   ```

3. **Point your domain to the server IP** (displayed at the end of installation)

4. **Upload your logo and finalize setup:**
   ```bash
   # Upload your logo file to the server first
   wget https://raw.githubusercontent.com/your-repo/augment-erp-installer/main/post_install_customization.sh
   chmod +x post_install_customization.sh
   sudo ./post_install_customization.sh /path/to/your/logo.png erp.yourdomain.com
   ```

## 📋 What the Script Does

### Main Installation (`augment_erp_installer.sh`)
- ✅ Sets up Ubuntu server with correct timezone
- ✅ Creates dedicated user for Frappe
- ✅ Installs all required packages (Python, Node.js, MariaDB, Redis, etc.)
- ✅ Configures MySQL with proper settings
- ✅ Installs and initializes Frappe Bench
- ✅ Creates ERPNext site with HRMS
- ✅ **Fixes Redis connection issues** (port 13000 → 6379)
- ✅ Applies Augment branding to all templates
- ✅ Sets up production environment with Nginx
- ✅ Configures firewall
- ✅ **Automatically installs SSL certificates** (if DNS is configured)

### Post-Installation (`post_install_customization.sh`)
- ✅ Uploads and configures custom logo
- ✅ Sets up SSL certificates
- ✅ Applies additional branding
- ✅ Rebuilds assets and restarts services

## 🎨 Customizations Applied

The scripts automatically apply the following Augment branding:

### Files Modified:
- `about.js` - Updates about dialog
- `hooks.py` - Changes app title, publisher, logo URLs
- `splash_screen.html` - Updates loading screen logo
- `standard.html` - Updates email template branding
- `login.html` - Updates login page references

### Branding Changes:
- App name: "Frappe Framework" → "AugmentERP"
- Publisher: "Frappe Technologies" → "Augment Technologies"
- Website: frappe.io → augmenterp.com
- Support email: → support@augmenterp.com
- Logo: Frappe logo → Augment logo
- Copyright: © Augment Technologies

## 🔧 Configuration

### Default Settings:
- **Frappe User:** `augment`
- **Site Name:** `erp.augment.cfd`
- **Admin Password:** `admin123`
- **MySQL Root Password:** `AugmentERP2025!`
- **Timezone:** `UTC`

### Customizing Settings:
Edit the variables at the top of `augment_erp_installer.sh`:
```bash
FRAPPE_USER="your-user"
SITE_NAME="your-domain.com"
MYSQL_ROOT_PASSWORD="your-password"
ADMIN_PASSWORD="your-admin-password"
TIMEZONE="Your/Timezone"
```

## 🌐 Post-Installation Steps

1. **DNS Configuration:**
   - Point your domain A record to the server IP
   - Wait for DNS propagation (usually 5-15 minutes)

2. **Logo Upload:**
   - Upload your logo (recommended: 200x50px PNG with transparent background)
   - Run the post-installation script

3. **SSL Certificate:**
   - **Automatically installed** if DNS points to server
   - If it fails, run: `sudo certbot --nginx` manually

4. **First Login:**
   - URL: `https://your-domain.com`
   - Username: `Administrator`
   - Password: `admin123` (or your custom password)

## 🚨 Troubleshooting

### Common Issues:

**1. Redis Connection Error:**
- Fixed automatically in the script
- Configures Redis to use port 6379 instead of 13000

**2. Permission Errors:**
- Script creates proper user and sets permissions
- Runs bench commands as the frappe user, not root

**3. Site Not Found:**
- Script configures multi-tenancy and domain settings
- Adds entries to hosts file

**4. SSL Issues:**
- Ensure domain points to server IP before running certbot
- Use the post-installation script for automated SSL setup

### Log Files:
- Installation log: `/var/log/augment-erp-install.log`
- Bench logs: `/home/augment/frappe-bench/logs/`
- Nginx logs: `/var/log/nginx/`

## 📞 Support

For issues or questions:
- Email: support@augmenterp.com
- GitHub Issues: [Create an issue](https://github.com/your-repo/issues)

## 📄 License

MIT License - See LICENSE file for details.

---

**Built with ❤️ by Augment Technologies**
# augment_erp
