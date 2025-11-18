#!/bin/bash

###############################################################################
# Docker CE Installation Script for Rocky Linux 9.6
# Description: Installs the latest version of Docker CE on Rocky Linux 9.6
# Author: Auto-generated
# Date: 2025-11-18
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
        lvm2

    log_info "Dependencies installed successfully"
}

# Add Docker repository
add_docker_repo() {
    log_info "Adding Docker CE repository..."

    dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo

    log_info "Docker repository added successfully"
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
