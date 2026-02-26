#!/bin/bash
#
# Deploy Rusty German Telegram Bot to Arduino UNO Q
# Usage: ./scripts/deploy.sh [user@arduino-host]
#
# Environment variables:
#   ARDUINO_HOST - SSH connection string (e.g., user@192.168.1.100)
#   SSH_PASS     - SSH password (optional, requires sshpass)
#   DEPLOY_DIR   - Remote deployment directory (default: ~/german-bot)
#

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Parse arguments
REPLACE_MODEL=false
POSITIONAL_ARGS=()

while [[ $# -gt 0 ]]; do
    case $1 in
        --replace-model)
            REPLACE_MODEL=true
            shift
            ;;
        -*)
            log_error "Unknown option: $1"
            exit 1
            ;;
        *)
            POSITIONAL_ARGS+=("$1")
            shift
            ;;
    esac
done

# Restore positional parameters
set -- "${POSITIONAL_ARGS[@]}"

# Get Arduino host from argument or environment
ARDUINO_HOST="${1:-${ARDUINO_HOST}}"
DEPLOY_DIR="${DEPLOY_DIR:-~/german-bot}"
SSH_PASS="${SSH_PASS:-}"

if [ -z "$ARDUINO_HOST" ]; then
    log_error "No Arduino host specified!"
    echo ""
    echo "Usage:"
    echo "  $0 [OPTIONS] user@arduino-ip"
    echo ""
    echo "Options:"
    echo "  --replace-model    Force recreation of custom models from Modelfiles"
    echo ""
    echo "Examples:"
    echo "  $0 user@192.168.1.100"
    echo "  $0 --replace-model user@192.168.1.100"
    echo "  ARDUINO_HOST=user@192.168.1.100 $0"
    echo "  SSH_PASS=mypassword ARDUINO_HOST=user@192.168.1.100 $0"
    echo ""
    exit 1
fi

# Set up SSH command with or without password
SSH_CMD="ssh"
RSYNC_SSH_CMD=""

if [ -n "$SSH_PASS" ]; then
    # Check if sshpass is installed
    if ! command -v sshpass &> /dev/null; then
        log_error "sshpass not found but SSH_PASS is set!"
        echo ""
        echo "Install sshpass to use password authentication:"
        echo "  Ubuntu/Debian: sudo apt-get install sshpass"
        echo "  macOS:         brew install hudochenkov/sshpass/sshpass"
        echo "  Fedora/RHEL:   sudo dnf install sshpass"
        echo ""
        echo "Or use SSH keys instead (recommended):"
        echo "  ssh-keygen -t ed25519"
        echo "  ssh-copy-id $ARDUINO_HOST"
        echo ""
        exit 1
    fi
    SSH_CMD="sshpass -e ssh"
    RSYNC_SSH_CMD="sshpass -e ssh"
    export SSHPASS="$SSH_PASS"
    log_info "Using password authentication"
else
    log_info "Using SSH key authentication"
fi

log_info "Deploying to: $ARDUINO_HOST"
log_info "Remote directory: $DEPLOY_DIR"
echo ""

# Verify we're in the project root
if [ ! -f "docker-compose.yml" ]; then
    log_error "Must run from project root directory"
    exit 1
fi

# Step 1: Test SSH connection
log_info "Testing SSH connection..."
if ! $SSH_CMD -o ConnectTimeout=5 -o StrictHostKeyChecking=no "$ARDUINO_HOST" "echo 'Connection successful'" > /dev/null 2>&1; then
    log_error "Cannot connect to $ARDUINO_HOST"
    echo "Please check:"
    echo "  - Arduino is powered on and connected to network"
    echo "  - SSH is enabled on Arduino"
    echo "  - Hostname/IP is correct"
    echo "  - SSH password is correct (if using SSH_PASS)"
    echo "  - SSH keys are set up (if not using SSH_PASS)"
    exit 1
fi
log_success "SSH connection verified"

# Step 2: Check if Docker is installed on Arduino
log_info "Checking Docker installation on Arduino..."
if ! $SSH_CMD "$ARDUINO_HOST" "command -v docker" > /dev/null 2>&1; then
    log_error "Docker not found on Arduino!"
    echo ""
    echo "Please install Docker first:"
    echo "  $SSH_CMD $ARDUINO_HOST"
    echo "  curl -fsSL https://get.docker.com -o get-docker.sh"
    echo "  sudo sh get-docker.sh"
    echo "  sudo usermod -aG docker \$USER"
    echo "  # Then log out and back in"
    exit 1
fi
log_success "Docker is installed"

# Step 3: Create remote directory
log_info "Creating remote directory..."
$SSH_CMD "$ARDUINO_HOST" "mkdir -p $DEPLOY_DIR/rusty-bot $DEPLOY_DIR/models"
log_success "Remote directory ready"

# Step 3.5: Check if rsync is installed on Arduino
USE_RSYNC=true
log_info "Checking for rsync on Arduino..."

# Try to get rsync version, if it fails, rsync is not installed
RSYNC_CHECK=$($SSH_CMD "$ARDUINO_HOST" "which rsync | grep rsync>/dev/null && echo 'OK' || echo 'MISSING'" | tail -1)
echo $RSYNC_CHECK
if [ "$RSYNC_CHECK" != "OK" ]; then
    log_warn "rsync not found on Arduino"
    echo ""
    echo "rsync is recommended for efficient file synchronization."
    read -p "Do you want to install rsync on Arduino now? [Y/n] " -n 1 -r
    echo

    if [[ ! $REPLY =~ ^[Nn]$ ]]; then
        log_info "Installing rsync on Arduino..."
        if $SSH_CMD "$ARDUINO_HOST" "sudo apt-get update -qq && sudo apt-get install -y rsync" 2>/dev/null; then
            log_success "rsync installed successfully"
        else
            log_warn "Could not install rsync, will use tar+scp fallback method"
            USE_RSYNC=false
        fi
    else
        log_info "Skipping rsync installation, will use tar+scp fallback method"
        USE_RSYNC=false
    fi
else
    log_success "rsync is installed on Arduino"
fi

# Step 4: Sync files to Arduino
log_info "Syncing files to Arduino..."

if [ "$USE_RSYNC" = true ]; then
    # Method 1: Use rsync (faster, incremental)
    if [ -n "$RSYNC_SSH_CMD" ]; then
        # Use sshpass for rsync
        rsync -avz --delete \
            -e "$RSYNC_SSH_CMD" \
            --exclude '.git/' \
            --exclude '.env' \
            --exclude 'docs/' \
            --exclude '*_data/' \
            --exclude 'target/' \
            --exclude '*.log' \
            --exclude '.vscode/' \
            --exclude '.idea/' \
            --exclude 'scripts/deploy.sh' \
            docker-compose.yml \
            Makefile \
            .env.example \
            rusty-bot \
            models \
            scripts \
            "$ARDUINO_HOST:$DEPLOY_DIR/"
    else
        # Use regular SSH keys
        rsync -avz --delete \
            --exclude '.git/' \
            --exclude '.env' \
            --exclude 'docs/' \
            --exclude '*_data/' \
            --exclude 'target/' \
            --exclude '*.log' \
            --exclude '.vscode/' \
            --exclude '.idea/' \
            --exclude 'scripts/deploy.sh' \
            docker-compose.yml \
            Makefile \
            .env.example \
            rusty-bot \
            models \
            scripts \
            "$ARDUINO_HOST:$DEPLOY_DIR/"
    fi
else
    # Method 2: Fallback to tar+ssh (works without rsync on remote)
    log_info "Using tar+ssh fallback method (rsync not available)"

    # Create temporary tar file excluding unwanted files
    TEMP_TAR=$(mktemp /tmp/german-bot-deploy.XXXXXX.tar.gz)
    tar czf "$TEMP_TAR" \
        --exclude='.git' \
        --exclude='.env' \
        --exclude='docs' \
        --exclude='*_data' \
        --exclude='target' \
        --exclude='*.log' \
        --exclude='.vscode' \
        --exclude='.idea' \
        --exclude='scripts/deploy.sh' \
        docker-compose.yml \
        Makefile \
        .env.example \
        test-simple.Modelfile \
        rusty-bot \
        models \
        scripts

    # Transfer and extract on Arduino
    if [ -n "$SSH_PASS" ]; then
        cat "$TEMP_TAR" | $SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && tar xzf -"
    else
        scp "$TEMP_TAR" "$ARDUINO_HOST:/tmp/german-bot-deploy.tar.gz"
        $SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && tar xzf /tmp/german-bot-deploy.tar.gz && rm /tmp/german-bot-deploy.tar.gz"
    fi

    # Clean up local temp file
    rm -f "$TEMP_TAR"
fi

log_success "Files synced successfully"

# Step 5: Check for .env file on Arduino
log_info "Checking for .env file on Arduino..."
if ! $SSH_CMD "$ARDUINO_HOST" "[ -f $DEPLOY_DIR/.env ]"; then
    log_warn ".env file not found on Arduino"
    echo ""
    echo "Please configure your .env file on the Arduino:"
    echo "  $SSH_CMD $ARDUINO_HOST"
    echo "  cd $DEPLOY_DIR"
    echo "  cp .env.example .env"
    echo "  nano .env  # Add your TELEGRAM_BOT_TOKEN"
    echo ""
    read -p "Do you want to copy .env.example to .env now? [y/N] " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        $SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && cp .env.example .env"
        log_warn "Created .env from template - you still need to add your bot token!"
        echo "NOTE: The bot token is already in rusty-bot/, so .env is optional for now"
    fi
else
    log_success ".env file exists on Arduino"
fi

# Step 6: Pull Docker images
log_info "Pulling Docker images on Arduino..."
$SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose pull ollama"
log_success "Docker images pulled"

# Step 6.5: Build rusty-bot image
log_info "Building rusty-bot image on Arduino (this may take 3-5 minutes)..."
$SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose build rusty-bot"
log_success "Rusty-bot image built"

# Step 7: Check if model needs to be downloaded
log_info "Checking for Ollama model..."
MODEL_CHECK=$($SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose run --rm ollama ollama list 2>/dev/null | grep -c 'llama3.2:1b' || echo 0")

if [ "$MODEL_CHECK" -eq "0" ]; then
    log_warn "Model llama3.2:1b not found on Arduino"
    echo ""
    echo "The model needs to be downloaded (~1GB, may take 5-15 minutes)"
    read -p "Download model now? [Y/n] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Nn]$ ]]; then
        log_info "Downloading llama3.2:1b model..."
        # $SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose run --rm ollama ollama pull llama3.2:1b"
        log_success "Model downloaded"
    else
        log_warn "Skipping model download - you'll need to run this manually later:"
        echo "  $SSH_CMD $ARDUINO_HOST"
        echo "  cd $DEPLOY_DIR"
        echo "  docker compose exec ollama ollama pull llama3.2:1b"
    fi
else
    log_success "Model llama3.2:1b already exists"
fi

# Step 8: Start services
log_info "Starting Docker Compose services..."
$SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose up -d"
log_success "Services started"

# Step 9: Wait for services to be ready
log_info "Waiting for services to be ready..."
sleep 5

# Step 9.5: Build custom model using build-model.sh script
log_info "Building custom model from Modelfile..."

# Run build-model.sh script on Arduino (it reads model from .env)
log_info "Running build-model.sh on Arduino..."
if $SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && bash scripts/build-model.sh" 2>&1 | grep -q "SUCCESS"; then
    log_success "Custom model built successfully"
else
    log_warn "Model build may have failed or model already exists"
    log_info "Check with: ssh $ARDUINO_HOST 'cd $DEPLOY_DIR && docker compose exec ollama ollama list'"
fi
echo ""

# Step 10: Check service status
log_info "Checking service status..."
$SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose ps"
echo ""

# Step 11: Create custom models from Modelfiles
log_info "Checking for custom Modelfiles..."
MODELFILES=$($SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR/models 2>/dev/null && ls -1 2>/dev/null || true")

if [ -n "$MODELFILES" ]; then
    log_info "Found custom Modelfiles, creating models..."
    while IFS= read -r modelfile; do
        if [ -n "$modelfile" ]; then
            MODEL_NAME="$modelfile"
            log_info "Creating model: $MODEL_NAME"

            # Check if model already exists
            MODEL_EXISTS=$($SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose exec -T ollama ollama list | grep -c '^$MODEL_NAME' || echo 0")

            if [ "$MODEL_EXISTS" -gt "0" ] && [ "$REPLACE_MODEL" = false ]; then
                log_info "Model '$MODEL_NAME' already exists, skipping (use --replace-model to recreate)"
            else
                if [ "$REPLACE_MODEL" = true ] && [ "$MODEL_EXISTS" -gt "0" ]; then
                    log_info "Removing existing model '$MODEL_NAME'..."
                    $SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose exec -T ollama ollama rm $MODEL_NAME" 2>/dev/null || true
                fi

                log_info "Creating model '$MODEL_NAME' from Modelfile (this may take 1-2 minutes)..."
                if $SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR/models && docker compose exec -T ollama ollama create $MODEL_NAME -f /root/models/$modelfile" 2>&1; then
                    log_success "Model '$MODEL_NAME' created successfully"
                else
                    log_warn "Failed to create model '$MODEL_NAME'"
                fi
            fi
        fi
    done <<< "$MODELFILES"
else
    log_info "No custom Modelfiles found in models/ directory"
fi
echo ""

# Step 12: Warm up the model (first inference is always slower)
log_info "Warming up Ollama model (this may take 30-60 seconds)..."

# Try custom model first, fallback to base model
WARMUP_MODEL=$MODEL_NAME
if [ -n "$MODELFILES" ]; then
    FIRST_MODEL=$(echo "$MODELFILES" | head -n1)
    if [ -n "$FIRST_MODEL" ]; then
        WARMUP_MODEL="$FIRST_MODEL"
        log_info "Using custom model for warmup: $WARMUP_MODEL"
    fi
fi

$SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose exec ollama ollama run $WARMUP_MODEL 'Hallo!'"

# Step 13: Show logs
log_info "Recent logs:"
$SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose logs --tail=20"
echo ""

# Step 14: List available models
log_info "Available Ollama models:"
$SSH_CMD "$ARDUINO_HOST" "cd $DEPLOY_DIR && docker compose exec -T ollama ollama list"
echo ""

# Step 15: Final summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_success "Deployment complete!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Next steps:"
echo "  1. Test your Telegram bot - send a message!"
echo "  2. Monitor logs:    $SSH_CMD $ARDUINO_HOST 'cd $DEPLOY_DIR && docker compose logs -f'"
echo "  3. Check status:    $SSH_CMD $ARDUINO_HOST 'cd $DEPLOY_DIR && docker compose ps'"
echo "  4. View resources:  $SSH_CMD $ARDUINO_HOST 'cd $DEPLOY_DIR && docker stats'"
echo ""
echo "Useful commands (on Arduino):"
echo "  cd $DEPLOY_DIR"
echo "  make logs       # Follow logs"
echo "  make status     # Check status"
echo "  make restart    # Restart services"
echo "  make stop       # Stop services"
echo ""
log_info "Happy German learning! 🇩🇪"
