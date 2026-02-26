#!/bin/bash
#
# Diagnose and fix Docker space issues on Arduino
# Usage: ./scripts/fix-docker-space.sh
#

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "Docker Space Diagnostics"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 1. Check disk space
log_info "Checking disk space..."
df -h
echo ""

# 2. Check inodes
log_info "Checking inodes..."
df -i
echo ""

# 3. Check Docker root directory
log_info "Docker storage location:"
docker info 2>/dev/null | grep "Docker Root Dir" || echo "Could not get Docker info"
echo ""

# 4. Show Docker disk usage
log_info "Docker disk usage breakdown:"
docker system df
echo ""

# 5. Check which partition is full
log_info "Checking partition usage..."
DOCKER_ROOT=$(docker info 2>/dev/null | grep "Docker Root Dir" | awk '{print $4}')
if [ -n "$DOCKER_ROOT" ]; then
    log_info "Docker is using: $DOCKER_ROOT"
    df -h "$DOCKER_ROOT"
else
    log_warn "Could not determine Docker root directory"
fi
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "Recommended Actions"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "1. Clean up Docker resources (safe):"
echo "   docker system prune -a"
echo ""

echo "2. Clean up Docker AND volumes (removes data):"
echo "   docker system prune -a --volumes"
echo ""

echo "3. Remove unused images:"
echo "   docker image prune -a"
echo ""

echo "4. Check what's taking space:"
echo "   du -sh /var/lib/docker/*"
echo ""

echo "5. If /tmp or /var/tmp is full:"
echo "   sudo rm -rf /tmp/* /var/tmp/*"
echo ""

read -p "Do you want to clean up Docker now (removes unused images/containers)? [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    log_info "Cleaning up Docker..."
    docker system prune -a -f
    log_success "Docker cleanup complete!"
    echo ""
    log_info "New disk usage:"
    docker system df
fi
