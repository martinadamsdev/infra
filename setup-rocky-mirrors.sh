#!/bin/bash

###############################################################################
# Rocky Linux Mirror Setup Script for Tencent Cloud
# Description: Configures Rocky Linux 9.x to use Tencent Cloud mirrors
#              Optimized with internal/external mirror fallback
# Author: Auto-generated
# Date: 2025-11-18
# Reference: /Users/martinadamsdev/workspace/crew-service-backend/Dockerfile
###############################################################################

set -e  # Exit on error
set -u  # Exit on undefined variable

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}==>${NC} $1"
}

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "This script must be run as root or with sudo"
        exit 1
    fi
}

# Check OS version
check_os() {
    log_info "Checking OS version..."
    if [[ -f /etc/rocky-release ]]; then
        local version=$(cat /etc/rocky-release)
        log_info "Detected: $version"

        if [[ ! "$version" =~ "Rocky Linux release 9" ]]; then
            log_warn "This script is designed for Rocky Linux 9.x, but you have: $version"
            read -p "Do you want to continue anyway? (y/n) " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                exit 1
            fi
        fi
    else
        log_error "This script is designed for Rocky Linux 9.x"
        exit 1
    fi
}

# Test Tencent Cloud mirror availability
test_tencent_mirror() {
    local mirror_url=$1
    local test_url="${mirror_url}/rocky/9/BaseOS/x86_64/os/repodata/repomd.xml"

    log_step "Testing mirror: $mirror_url"

    # Test with timeout of 5 seconds
    if curl --connect-timeout 5 --max-time 10 -f -s -o /dev/null "$test_url" 2>/dev/null; then
        return 0
    else
        return 1
    fi
}

# Backup existing repository files
backup_repos() {
    log_info "Backing up existing repository files..."

    local backup_dir="/etc/yum.repos.d/backup-$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$backup_dir"

    if ls /etc/yum.repos.d/[Rr]ocky*.repo 1> /dev/null 2>&1; then
        cp /etc/yum.repos.d/[Rr]ocky*.repo "$backup_dir/"
        log_info "Backup created at: $backup_dir"
    else
        log_warn "No Rocky repository files found to backup"
    fi
}

# Configure Rocky Linux mirrors
configure_mirrors() {
    log_info "Configuring Rocky Linux mirrors with Tencent Cloud..."

    # Define mirror URLs (internal network first, external as fallback)
    # Official Tencent Cloud documentation: https://www.tencentcloud.com/zh/document/product/213/8623
    local INTERNAL_MIRROR="http://mirrors.tencentyun.com"      # Internal network (faster for Tencent Cloud)
    local EXTERNAL_MIRROR="https://mirrors.cloud.tencent.com"  # Public network
    local SELECTED_MIRROR=""

    # Try internal mirror first
    if test_tencent_mirror "$INTERNAL_MIRROR"; then
        SELECTED_MIRROR="$INTERNAL_MIRROR"
        log_info "✓ Using internal Tencent Cloud mirror (mirrors.tencentyun.com)"
    elif test_tencent_mirror "$EXTERNAL_MIRROR"; then
        SELECTED_MIRROR="$EXTERNAL_MIRROR"
        log_info "✓ Using external Tencent Cloud mirror (mirrors.cloud.tencent.com)"
    else
        log_error "Both Tencent Cloud mirrors are unavailable"
        log_error "Please check your network connection"
        exit 1
    fi

    # Replace official mirrors with Tencent Cloud mirror
    log_step "Replacing official mirrors with: $SELECTED_MIRROR"

    # Find all Rocky repo files (handles both Rocky 8 and 9 naming conventions)
    local repo_files=$(ls /etc/yum.repos.d/[Rr]ocky*.repo 2>/dev/null || true)

    if [[ -z "$repo_files" ]]; then
        log_error "No Rocky repository files found in /etc/yum.repos.d/"
        exit 1
    fi

    # Perform sed replacements
    # 1. Comment out mirrorlist
    # 2. Uncomment and replace baseurl
    sed -e 's|^mirrorlist=|#mirrorlist=|g' \
        -e 's|^#baseurl=http://dl.rockylinux.org/$contentdir|baseurl='"${SELECTED_MIRROR}"'/rocky|g' \
        -i.bak $repo_files

    log_info "Repository files updated successfully"

    # Show which files were modified
    for file in $repo_files; do
        log_info "  Modified: $file"
    done
}

# Configure EPEL mirrors (optional but recommended)
configure_epel_mirrors() {
    log_info "Checking for EPEL repositories..."

    if ls /etc/yum.repos.d/epel*.repo 1> /dev/null 2>&1; then
        log_step "Configuring EPEL mirrors with Tencent Cloud..."

        # Use the same selected mirror from previous step
        local MIRROR_BASE=""
        if grep -q "mirrors.tencentyun.com" /etc/yum.repos.d/[Rr]ocky*.repo 2>/dev/null; then
            MIRROR_BASE="http://mirrors.tencentyun.com"
        else
            MIRROR_BASE="https://mirrors.cloud.tencent.com"
        fi

        log_info "Using mirror: $MIRROR_BASE"

        sed -e 's|^metalink=|#metalink=|g' \
            -e 's|^#baseurl=|baseurl=|g' \
            -e 's!https\?://download\.fedoraproject\.org/pub/epel!'"${MIRROR_BASE}"'/epel!g' \
            -e 's!https\?://download\.example/pub/epel!'"${MIRROR_BASE}"'/epel!g' \
            -i.bak /etc/yum.repos.d/epel*.repo

        log_info "EPEL repositories configured successfully"
    else
        log_info "No EPEL repositories found (skipping)"
    fi
}

# Clean and rebuild cache
rebuild_cache() {
    log_info "Cleaning and rebuilding repository cache..."

    dnf clean all
    rm -rf /var/cache/dnf
    dnf makecache

    log_info "Repository cache rebuilt successfully"
}

# Verify configuration
verify_configuration() {
    log_info "Verifying mirror configuration..."

    log_step "Testing repository access..."
    if dnf repolist &>/dev/null; then
        log_info "✓ Repository access verified successfully"
    else
        log_error "Failed to access repositories"
        exit 1
    fi

    # Show active repositories
    log_info "Active repositories:"
    dnf repolist | grep -E "^(repo id|baseos|appstream|extras)" || true
}

# Display summary
display_summary() {
    echo
    log_info "============================================"
    log_info "Rocky Linux Mirror Configuration Complete!"
    log_info "============================================"

    # Detect which mirror was used
    if grep -q "mirrors.tencentyun.com" /etc/yum.repos.d/[Rr]ocky*.repo 2>/dev/null; then
        echo "  Mirror: Tencent Cloud Internal (mirrors.tencentyun.com)"
    elif grep -q "mirrors.cloud.tencent.com" /etc/yum.repos.d/[Rr]ocky*.repo 2>/dev/null; then
        echo "  Mirror: Tencent Cloud External (mirrors.cloud.tencent.com)"
    fi

    log_info "============================================"
    log_info "Next steps:"
    echo "  - Test package installation: dnf install -y vim"
    echo "  - Update system: dnf update -y"
    echo "  - Install Docker: ./docker.sh"
    log_info "============================================"
    echo
}

# Main process
main() {
    log_info "Starting Rocky Linux mirror configuration for Tencent Cloud..."
    echo

    check_root
    check_os
    backup_repos
    configure_mirrors
    configure_epel_mirrors
    rebuild_cache
    verify_configuration

    echo
    display_summary

    log_info "Configuration script completed successfully!"
}

# Run main function
main "$@"
