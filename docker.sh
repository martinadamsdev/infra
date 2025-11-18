#!/bin/bash

###############################################################################
# Docker CE Installation Script for Rocky Linux 9.6
# Description: Installs the latest version of Docker CE on Rocky Linux 9.6
#              Optimized for Tencent Cloud with internal/external mirror fallback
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

# Remove old Docker versions
remove_old_docker() {
    log_info "Removing old Docker versions if present..."

    dnf remove -y \
        docker \
        docker-client \
        docker-client-latest \
        docker-common \
        docker-latest \
        docker-latest-logrotate \
        docker-logrotate \
        docker-engine \
        podman \
        runc \
        2>/dev/null || true

    log_info "Old Docker versions removed (if any existed)"
}

# Install required packages
install_dependencies() {
    log_info "Installing required dependencies..."

    dnf install -y \
        dnf-plugins-core \
        yum-utils \
        device-mapper-persistent-data \
        lvm2 \
        curl \
        wget

    log_info "Dependencies installed successfully"
}

# Test Tencent Cloud mirror availability
test_tencent_mirror() {
    local mirror_url=$1
    local test_url="${mirror_url}/docker-ce/linux/centos/docker-ce.repo"

    log_info "Testing mirror: $mirror_url"

    # Test with timeout of 5 seconds
    if curl --connect-timeout 5 --max-time 10 -f -s -o /dev/null "$test_url" 2>/dev/null; then
        return 0
    else
        return 1
    fi
}

# Add Docker repository using Tencent Cloud mirrors
add_docker_repo() {
    log_info "Configuring Docker CE repository with Tencent Cloud mirror..."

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

    # Download the official repo file first
    log_info "Downloading Docker CE repository configuration..."

    # Try multiple methods to download the repo file
    local download_success=false

    # Method 1: Try wget with IPv4 only and no certificate check
    if wget --inet4-only --no-check-certificate -O /etc/yum.repos.d/docker-ce.repo \
        https://download.docker.com/linux/centos/docker-ce.repo 2>/dev/null; then
        download_success=true
        log_info "Downloaded using wget (IPv4)"
    # Method 2: Try curl with IPv4 only
    elif curl -4 -fsSL -o /etc/yum.repos.d/docker-ce.repo \
        https://download.docker.com/linux/centos/docker-ce.repo 2>/dev/null; then
        download_success=true
        log_info "Downloaded using curl (IPv4)"
    # Method 3: Try downloading from Tencent mirror directly
    elif curl -fsSL -o /etc/yum.repos.d/docker-ce.repo \
        "${SELECTED_MIRROR}/docker-ce/linux/centos/docker-ce.repo" 2>/dev/null; then
        download_success=true
        log_info "Downloaded from Tencent Cloud mirror directly"
    fi

    if [ "$download_success" = false ]; then
        log_error "Failed to download Docker CE repository file"
        log_error "Tried multiple methods (wget, curl, direct mirror)"
        exit 1
    fi

    # Replace official URL with Tencent Cloud mirror
    # Reference: https://mirrors.tencent.com/help/docker-ce.html
    log_info "Replacing with Tencent Cloud mirror: $SELECTED_MIRROR"
    sed -i "s+https\?://download.docker.com+${SELECTED_MIRROR}/docker-ce+g" \
        /etc/yum.repos.d/docker-ce.repo

    # Generate DNF cache
    log_info "Updating repository cache..."
    dnf makecache

    log_info "Docker repository configured successfully with Tencent Cloud mirror"
}

# Install Docker CE
install_docker() {
    log_info "Installing Docker CE (latest version)..."

    dnf install -y \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin

    log_info "Docker CE installed successfully"
}

# Start and enable Docker service
start_docker() {
    log_info "Starting and enabling Docker service..."

    systemctl start docker
    systemctl enable docker

    log_info "Docker service started and enabled"
}

# Verify installation
verify_installation() {
    log_info "Verifying Docker installation..."

    if docker --version; then
        log_info "Docker version: $(docker --version)"
    else
        log_error "Docker installation verification failed"
        exit 1
    fi

    log_info "Running hello-world container to verify..."
    if docker run --rm hello-world &>/dev/null; then
        log_info "Docker is working correctly!"
    else
        log_error "Docker test container failed"
        exit 1
    fi
}

# Add user to docker group (optional)
add_user_to_docker_group() {
    log_info "Docker group configuration..."

    if [[ -n "${SUDO_USER:-}" ]]; then
        read -p "Add user '$SUDO_USER' to docker group? (y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            usermod -aG docker "$SUDO_USER"
            log_info "User '$SUDO_USER' added to docker group"
            log_warn "Please log out and log back in for group changes to take effect"
        fi
    else
        log_info "Skipping user group addition (no SUDO_USER detected)"
    fi
}

# Display summary
display_summary() {
    log_info "============================================"
    log_info "Docker CE Installation Complete!"
    log_info "============================================"
    docker --version
    docker compose version
    log_info "============================================"
    log_info "Useful commands:"
    echo "  - Check Docker status: systemctl status docker"
    echo "  - View Docker info: docker info"
    echo "  - Run a test container: docker run hello-world"
    echo "  - View running containers: docker ps"
    echo "  - View all containers: docker ps -a"
    echo "  - View images: docker images"
    log_info "============================================"
}

# Main installation process
main() {
    log_info "Starting Docker CE installation for Rocky Linux 9.6..."
    echo

    check_root
    check_os
    remove_old_docker
    install_dependencies
    add_docker_repo
    install_docker
    start_docker
    verify_installation
    add_user_to_docker_group

    echo
    display_summary

    log_info "Installation script completed successfully!"
}

# Run main function
main "$@"
