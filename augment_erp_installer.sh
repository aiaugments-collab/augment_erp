#!/bin/bash

# ==================================================================================
# AUGMENT ERP (ERPNext v15) - AUTOMATED INSTALLATION SCRIPT
# ==================================================================================
# This script automates the complete installation of ERPNext v15 with Augment branding
# 
# Prerequisites:
# - Ubuntu 22.04 LTS server
# - Root access
# - Domain name pointing to server IP (optional, can be configured later)
# 
# Usage: 
# 1. Download this script to your server
# 2. Make it executable: chmod +x augment_erp_installer.sh
# 3. Run as root: sudo ./augment_erp_installer.sh
# 
# Author: Augment Technologies
# Date: 2025
# ==================================================================================

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration variables
FRAPPE_USER="augment"
SITE_NAME="erp.augment.cfd"
MYSQL_ROOT_PASSWORD="AugmentERP2025!"
ADMIN_PASSWORD="admin123"
TIMEZONE="UTC"
SSL_EMAIL="admin@augment.cfd"  # Email for SSL certificate

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
    exit 1
}

warning() {
    echo -e "${YELLOW}[WARNING] $1${NC}"
}

info() {
    echo -e "${BLUE}[INFO] $1${NC}"
}

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root. Use: sudo ./augment_erp_installer.sh"
    fi
}

# Get server IP
get_server_ip() {
    SERVER_IP=$(curl -s ifconfig.me || curl -s ipinfo.io/ip || curl -s icanhazip.com)
    if [[ -z "$SERVER_IP" ]]; then
        warning "Could not detect server IP automatically"
        read -p "Please enter your server IP address: " SERVER_IP
    fi
    log "Server IP: $SERVER_IP"
}

# Step 1: Server Setup
setup_server() {
    log "Setting up server..."
    
    # Update system
    apt-get update -y
    apt-get upgrade -y
    
    # Set timezone
    timedatectl set-timezone "$TIMEZONE"
    log "Timezone set to $TIMEZONE"
    
    # Create frappe user
    if id "$FRAPPE_USER" &>/dev/null; then
        warning "User $FRAPPE_USER already exists"
    else
        adduser --disabled-password --gecos "" "$FRAPPE_USER"
        usermod -aG sudo "$FRAPPE_USER"
        log "Created user: $FRAPPE_USER"
    fi
    
    # Set password for frappe user (optional)
    echo "$FRAPPE_USER:$ADMIN_PASSWORD" | chpasswd
}

# Step 2: Install Required Packages
install_packages() {
    log "Installing required packages..."
    
    # Install Git
    apt-get install -y git
    
    # Install Python (Ubuntu 24.04 compatible)
    apt-get install -y python3-dev python3-setuptools python3-pip python3-venv
    
    # Install Software Properties Common
    apt-get install -y software-properties-common
    
    # Install MariaDB
    apt-get install -y mariadb-server mariadb-client
    
    # Install Redis
    apt-get install -y redis-server
    
    # Install other packages
    apt-get install -y xvfb libfontconfig wkhtmltopdf libmysqlclient-dev
    
    # Install CURL, NPM, and DNS utilities
    apt-get install -y curl npm dnsutils
    
    log "All packages installed successfully"
}

# Step 3: Configure MySQL
configure_mysql() {
    log "Configuring MySQL..."
    
    # Secure MySQL installation (automated) - Ubuntu 24.04 MariaDB compatible
    mysql -e "SET PASSWORD FOR 'root'@'localhost' = PASSWORD('$MYSQL_ROOT_PASSWORD');"
    mysql -e "DELETE FROM mysql.user WHERE User='';"
    mysql -e "DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');"
    mysql -e "DROP DATABASE IF EXISTS test;"
    mysql -e "DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';"
    mysql -e "FLUSH PRIVILEGES;"
    
    # Configure MySQL settings
    cat >> /etc/mysql/my.cnf << EOF

[mysqld]
character-set-client-handshake = FALSE
character-set-server = utf8mb4
collation-server = utf8mb4_unicode_ci

[mysql]
default-character-set = utf8mb4
EOF
    
    # Restart MySQL
    systemctl restart mysql
    log "MySQL configured successfully"
}

# Step 4: Install Node.js and Yarn
install_node() {
    log "Installing Node.js and Yarn..."
    
    # Install Node.js via NodeSource
    curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
    apt-get install -y nodejs
    
    # Install Yarn
    npm install -g yarn
    
    log "Node.js and Yarn installed successfully"
}

# Step 5: Install Frappe Bench
install_frappe_bench() {
    log "Installing Frappe Bench..."
    
    # Install frappe-bench
    pip3 install frappe-bench
    
    log "Frappe Bench installed successfully"
}

# Step 6: Initialize Frappe Bench (as frappe user)
initialize_bench() {
    log "Initializing Frappe Bench..."
    
    # Switch to frappe user and initialize bench
    sudo -u "$FRAPPE_USER" bash << EOF
cd /home/$FRAPPE_USER
bench init --frappe-branch version-15 frappe-bench
cd frappe-bench
chmod -R o+rx /home/$FRAPPE_USER/
EOF
    
    log "Frappe Bench initialized successfully"
}

# Step 7: Create Site and Install Apps
setup_site() {
    log "Creating site and installing apps..."
    
    sudo -u "$FRAPPE_USER" bash << EOF
cd /home/$FRAPPE_USER/frappe-bench

# Create new site
bench new-site $SITE_NAME --admin-password $ADMIN_PASSWORD --mariadb-root-password $MYSQL_ROOT_PASSWORD

# Get apps
bench get-app payments
bench get-app --branch version-15 erpnext
bench get-app hrms

# Fix Redis configuration BEFORE installing apps
bench set-config -g redis_cache "redis://127.0.0.1:6379"
bench set-config -g redis_queue "redis://127.0.0.1:6379"
bench set-config -g redis_socketio "redis://127.0.0.1:6379"
bench --site $SITE_NAME set-config redis_cache "redis://127.0.0.1:6379"
bench --site $SITE_NAME set-config redis_queue "redis://127.0.0.1:6379"
bench --site $SITE_NAME set-config redis_socketio "redis://127.0.0.1:6379"

# Install apps
bench --site $SITE_NAME install-app erpnext
bench --site $SITE_NAME install-app hrms

# Enable scheduler and disable maintenance mode
bench --site $SITE_NAME enable-scheduler
bench --site $SITE_NAME set-maintenance-mode off
EOF
    
    log "Site and apps installed successfully"
}

# Step 8: Apply Augment Branding
apply_branding() {
    log "Applying Augment branding..."
    
    # Update about.js
    cat > /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/js/frappe/ui/toolbar/about.js << 'EOF'
frappe.provide("frappe.ui.misc");
frappe.ui.misc.about = function () {
	if (!frappe.ui.misc.about_dialog) {
		var d = new frappe.ui.Dialog({ title: __("Augment Framework") });

		$(d.body).html(
			repl(
				`<div>
					<p>${__("Business Management Applications for the Web")}</p>
					<p><i class='fa fa-globe fa-fw'></i>
						${__("Website")}:
						<a href='#' target='_blank'>https://augmenterp.com</a></p>
					<p><i class='fa fa-github fa-fw'></i>
						${__("Source")}:
						<a href='#' target='_blank'>https://github.com/augmenterp</a></p>
					<p><i class='fa fa-envelope fa-fw'></i>
						${__("Support")}: <a href='mailto:support@augmenterp.com'>support@augmenterp.com</a></p>
					<hr>
					<h4>${__("Installed Apps")}</h4>
					<div id='about-app-versions'>${__("Loading versions...")}</div>
					<hr>
					<p class='text-muted'>${__("&copy; Augment Technologies and contributors")} </p>
					</div>`,
				frappe.app
			)
		);

		frappe.ui.misc.about_dialog = d;

		frappe.ui.misc.about_dialog.on_page_show = function () {
			if (!frappe.versions) {
				frappe.call({
					method: "frappe.utils.change_log.get_versions",
					callback: function (r) {
						show_versions(r.message);
					},
				});
			} else {
				show_versions(frappe.versions);
			}
		};

		var show_versions = function (versions) {
			var $wrap = $("#about-app-versions").empty();
			$.each(Object.keys(versions).sort(), function (i, key) {
				var v = versions[key];
				let text;
				if (v.branch) {
					text = $.format("<p><b>{0}:</b> v{1} ({2})<br></p>", [
						v.title,
						v.branch_version || v.version,
						v.branch,
					]);
				} else {
					text = $.format("<p><b>{0}:</b> v{1}<br></p>", [v.title, v.version]);
				}
				$(text).appendTo($wrap);
			});

			frappe.versions = versions;
		};
	}

	frappe.ui.misc.about_dialog.show();
};
EOF

    # Update hooks.py
    sed -i 's/app_title = "Frappe Framework"/app_title = "AugmentERP"/' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/hooks.py
    sed -i 's/app_publisher = "Frappe Technologies Pvt. Ltd."/app_publisher = "Augment Technologies"/' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/hooks.py
    sed -i 's|app_description = "Full stack web framework with Python, Javascript, MariaDB, Redis, Node"|app_description = "Augment Framework - Full stack web framework with Python, Javascript, MariaDB, Redis, Node"|' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/hooks.py
    sed -i 's|app_logo_url = "/assets/frappe/images/frappe-framework-logo.svg"|app_logo_url = "/assets/frappe/images/augment-logo.png"|' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/hooks.py
    sed -i 's|app_email = "developers@frappe.io"|app_email = "developers@augmenterp.com"|' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/hooks.py

    # Update splash screen
    sed -i 's|/assets/frappe/images/frappe-framework-logo.png|/assets/frappe/images/augment-logo.png|' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/templates/includes/splash_screen.html

    # Update email templates
    sed -i 's|https://frappeframework.com|https://augmenterp.com|' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/templates/emails/standard.html
    sed -i 's|/assets/frappe/images/frappe-framework-logo.png|/assets/frappe/images/augment-logo.png|' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/templates/emails/standard.html

    # Update login page
    sed -i 's|Login to {0}|Login to {0}|' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/www/login.html
    sed -i 's|Create a {0} Account|Create a {0} Account|' /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/www/login.html

    log "Augment branding applied successfully"
}

# Step 9: Setup Production
setup_production() {
    log "Setting up production configuration..."
    
    # Configure site for domain
    sudo -u "$FRAPPE_USER" bash << EOF
cd /home/$FRAPPE_USER/frappe-bench
bench config dns_multitenant off
bench use $SITE_NAME
bench --site $SITE_NAME set-config host_name "$SITE_NAME"
EOF
    
    # Add to hosts file
    echo "127.0.0.1 $SITE_NAME" >> /etc/hosts
    echo "$SERVER_IP $SITE_NAME" >> /etc/hosts
    
    # Setup production
    sudo bench setup production "$FRAPPE_USER" --yes
    
    # Setup nginx
    sudo -u "$FRAPPE_USER" bash << EOF
cd /home/$FRAPPE_USER/frappe-bench
bench setup nginx
EOF
    
    # Restart services
    systemctl reload nginx
    supervisorctl restart all
    
    log "Production setup completed"
}

# Step 10: Configure Firewall
configure_firewall() {
    log "Configuring firewall..."
    
    # Install and configure UFW
    apt-get install -y ufw
    
    # Allow necessary ports
    ufw allow 22,25,143,80,443,3306,3022,8000/tcp
    ufw --force enable
    
    log "Firewall configured successfully"
}

# Step 11: Setup SSL (automated)
setup_ssl() {
    log "Setting up SSL certificate..."
    
    # Install Certbot
    snap install core
    snap refresh core
    snap install --classic certbot
    ln -sf /snap/bin/certbot /usr/bin/certbot
    
    # Wait a moment for nginx to be fully ready
    sleep 10
    
    # Check if domain resolves to this server
    log "Checking DNS resolution for $SITE_NAME..."
    RESOLVED_IP=$(dig +short "$SITE_NAME" | tail -n1)
    if [[ "$RESOLVED_IP" != "$SERVER_IP" ]]; then
        warning "Domain $SITE_NAME does not resolve to this server IP ($SERVER_IP)"
        warning "Current resolution: $RESOLVED_IP"
        warning "Skipping SSL setup. You can run it manually later with:"
        warning "sudo certbot --nginx -d $SITE_NAME"
        return
    fi
    
    # Get SSL certificate automatically
    log "Installing SSL certificate for $SITE_NAME..."
    certbot --nginx \
        --non-interactive \
        --agree-tos \
        --email "$SSL_EMAIL" \
        --domains "$SITE_NAME" \
        --redirect
    
    if [[ $? -eq 0 ]]; then
        log "SSL certificate installed successfully!"
        log "Site is now available at: https://$SITE_NAME"
    else
        warning "SSL certificate installation failed. You can try manually:"
        warning "sudo certbot --nginx -d $SITE_NAME"
    fi
}

# Step 12: Final Configuration
final_configuration() {
    log "Performing final configuration..."
    
    # Build assets
    sudo -u "$FRAPPE_USER" bash << EOF
cd /home/$FRAPPE_USER/frappe-bench
bench build
bench --site $SITE_NAME clear-cache
EOF
    
    # Set proper permissions
    chown -R "$FRAPPE_USER:$FRAPPE_USER" /home/$FRAPPE_USER/frappe-bench
    chmod -R o+rx /home/$FRAPPE_USER/
    
    # Restart all services
    supervisorctl restart all
    systemctl reload nginx
    
    log "Final configuration completed"
}

# Step 13: Create logo placeholder
create_logo_placeholder() {
    log "Creating logo placeholder..."
    
    # Create a simple SVG logo placeholder
    mkdir -p /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images
    
    cat > /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images/augment-logo.png << 'EOF'
# This is a placeholder for your logo
# Replace this file with your actual augment-logo.png
# Recommended size: 200x50px with transparent background
EOF
    
    # Copy existing frappe logo as temporary placeholder
    cp /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images/frappe-framework-logo.svg /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images/augment-logo.svg || true
    
    chown -R "$FRAPPE_USER:$FRAPPE_USER" /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images/
    
    log "Logo placeholder created"
}

# Main installation function
main() {
    log "Starting Augment ERP Installation..."
    log "This will install ERPNext v15 with Augment branding"
    
    # Get confirmation
    read -p "Continue with installation? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        error "Installation cancelled"
    fi
    
    # Run installation steps
    check_root
    get_server_ip
    setup_server
    install_packages
    configure_mysql
    install_node
    install_frappe_bench
    initialize_bench
    setup_site
    apply_branding
    create_logo_placeholder
    setup_production
    configure_firewall
    setup_ssl
    final_configuration
    
    # Installation complete
    log "=========================================="
    log "AUGMENT ERP INSTALLATION COMPLETED!"
    log "=========================================="
    info "Site URL: https://$SITE_NAME (if SSL was successful)"
    info "Fallback URL: http://$SITE_NAME"
    info "Server IP: http://$SERVER_IP"
    info "Admin Username: Administrator"
    info "Admin Password: $ADMIN_PASSWORD"
    info "MySQL Root Password: $MYSQL_ROOT_PASSWORD"
    log "=========================================="
    warning "NEXT STEPS:"
    warning "1. If SSL failed: Point your domain DNS to this server IP: $SERVER_IP"
    warning "   Then run: sudo certbot --nginx -d $SITE_NAME"
    warning "2. Upload your logo to: /home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images/augment-logo.png"
    warning "3. Run 'bench build' after uploading your logo"
    warning "4. Use the post_install_customization.sh script for easy logo upload"
    log "=========================================="
    log "Installation log saved to: /var/log/augment-erp-install.log"
}

# Redirect output to log file
exec > >(tee -a /var/log/augment-erp-install.log)
exec 2>&1

# Run main installation
main "$@"
