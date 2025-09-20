#!/bin/bash

# ==================================================================================
# AUGMENT ERP - POST INSTALLATION CUSTOMIZATION SCRIPT
# ==================================================================================
# This script handles post-installation customizations like logo upload,
# SSL setup, and additional branding configurations
# 
# Usage: 
# 1. Upload your logo file to the server
# 2. Run: ./post_install_customization.sh /path/to/your/logo.png
# 
# Author: Augment Technologies
# Date: 2025
# ==================================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

FRAPPE_USER="augment"
SITE_NAME="erp.augment.cfd"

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

# Upload and configure logo
setup_logo() {
    local logo_path="$1"
    
    if [[ -z "$logo_path" ]]; then
        warning "No logo path provided. Skipping logo setup."
        return
    fi
    
    if [[ ! -f "$logo_path" ]]; then
        error "Logo file not found: $logo_path"
    fi
    
    log "Setting up custom logo..."
    
    # Copy logo to correct location
    cp "$logo_path" "/home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images/augment-logo.png"
    
    # Also create SVG version if PNG provided
    if [[ "$logo_path" == *.png ]]; then
        cp "$logo_path" "/home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images/augment-logo.svg"
    fi
    
    # Set proper permissions
    chown "$FRAPPE_USER:$FRAPPE_USER" "/home/$FRAPPE_USER/frappe-bench/apps/frappe/frappe/public/images/augment-logo.*"
    
    log "Logo uploaded successfully"
}

# Setup SSL certificate
setup_ssl() {
    log "Setting up SSL certificate..."
    
    # Check if certbot is installed
    if ! command -v certbot &> /dev/null; then
        log "Installing certbot..."
        snap install core
        snap refresh core
        snap install --classic certbot
        ln -sf /snap/bin/certbot /usr/bin/certbot
    fi
    
    # Get SSL certificate
    certbot --nginx --non-interactive --agree-tos --email admin@augment.cfd -d "$SITE_NAME"
    
    log "SSL certificate installed successfully"
}

# Build assets and restart services
rebuild_and_restart() {
    log "Building assets and restarting services..."
    
    sudo -u "$FRAPPE_USER" bash << EOF
cd /home/$FRAPPE_USER/frappe-bench
bench build --force
bench --site $SITE_NAME clear-cache
EOF
    
    # Restart services
    supervisorctl restart all
    systemctl reload nginx
    
    log "Services restarted successfully"
}

# Additional branding customizations
additional_branding() {
    log "Applying additional branding customizations..."
    
    # Update more branding elements
    sudo -u "$FRAPPE_USER" bash << EOF
cd /home/$FRAPPE_USER/frappe-bench

# Update website settings via bench
bench --site $SITE_NAME set-config app_name "Augment ERP"
bench --site $SITE_NAME set-config app_title "Augment ERP"

# Clear cache
bench --site $SITE_NAME clear-cache
EOF
    
    log "Additional branding applied"
}

# Configure domain and SSL
configure_domain() {
    local domain="$1"
    
    if [[ -n "$domain" ]]; then
        log "Configuring domain: $domain"
        
        # Update site configuration
        sudo -u "$FRAPPE_USER" bash << EOF
cd /home/$FRAPPE_USER/frappe-bench
bench --site $SITE_NAME set-config host_name "$domain"
bench setup nginx
EOF
        
        # Update hosts file
        if ! grep -q "$domain" /etc/hosts; then
            echo "127.0.0.1 $domain" >> /etc/hosts
        fi
        
        # Restart nginx
        systemctl reload nginx
        
        log "Domain configured: $domain"
    fi
}

# Main function
main() {
    local logo_path="$1"
    local domain="$2"
    
    log "Starting post-installation customization..."
    
    # Check if running as root
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root"
    fi
    
    # Setup logo if provided
    if [[ -n "$logo_path" ]]; then
        setup_logo "$logo_path"
    fi
    
    # Configure domain if provided
    if [[ -n "$domain" ]]; then
        configure_domain "$domain"
    fi
    
    # Apply additional branding
    additional_branding
    
    # Build and restart
    rebuild_and_restart
    
    # Setup SSL (optional)
    read -p "Setup SSL certificate now? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        setup_ssl
    fi
    
    log "Post-installation customization completed!"
    info "Your Augment ERP is ready at: https://$SITE_NAME"
}

# Show usage if no arguments
if [[ $# -eq 0 ]]; then
    echo "Usage: $0 [logo_path] [domain]"
    echo "Example: $0 /path/to/logo.png erp.mydomain.com"
    echo ""
    echo "Options:"
    echo "  logo_path  Path to your logo file (PNG/SVG)"
    echo "  domain     Your custom domain name"
    exit 1
fi

main "$@"
