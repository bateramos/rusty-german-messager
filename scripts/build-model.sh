#!/bin/bash
#
# Build custom Ollama model from Modelfile
# Reads model name from .env and builds it if Modelfile exists
#
# Usage: ./scripts/build-model.sh [model-name]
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

# Check if we're in project root
if [ ! -f "docker-compose.yml" ]; then
    log_error "Must run from project root directory"
    exit 1
fi

# Step 1: Check if Ollama is running
log_info "Checking if Ollama is running..."
if ! docker compose ps ollama | grep -q "healthy"; then
    log_error "Ollama container is not running!"
    echo ""
    echo "Start Ollama first:"
    echo "  docker compose up -d ollama"
    echo "  # or"
    echo "  make start"
    echo ""
    exit 1
fi
log_success "Ollama is running"

# Step 2: Get model name
MODEL_NAME=""

# Check if model name was passed as argument
if [ -n "$1" ]; then
    MODEL_NAME="$1"
    log_info "Using model from argument: $MODEL_NAME"
else
    # Try to read from .env
    if [ ! -f ".env" ]; then
        log_error "No .env file found and no model name provided!"
        echo ""
        echo "Usage:"
        echo "  $0 [model-name]"
        echo ""
        echo "Or create .env file with OLLAMA_MODEL variable"
        exit 1
    fi

    # Source .env and get OLLAMA_MODEL
    MODEL_NAME=$(grep "^OLLAMA_MODEL=" .env | cut -d'=' -f2 | tr -d '"' | tr -d "'")

    if [ -z "$MODEL_NAME" ]; then
        log_error "OLLAMA_MODEL not found in .env!"
        echo ""
        echo "Add to .env:"
        echo "  OLLAMA_MODEL=test"
        echo ""
        echo "Or pass model name as argument:"
        echo "  $0 test"
        exit 1
    fi

    log_info "Using model from .env: $MODEL_NAME"
fi

# Step 3: Check for Modelfile
MODELFILE=""

# Check common locations (prioritize models/ folder)
if [ -f "models/$MODEL_NAME" ]; then
    MODELFILE="models/$MODEL_NAME"
elif [ -f "models/$MODEL_NAME.Modelfile" ]; then
    MODELFILE="models/$MODEL_NAME.Modelfile"
elif [ -f "models/Modelfile.$MODEL_NAME" ]; then
    MODELFILE="models/Modelfile.$MODEL_NAME"
else
    log_error "Modelfile not found for '$MODEL_NAME'!"
    echo ""
    echo "Searched in:"
    echo "  - models/$MODEL_NAME"
    echo "  - models/$MODEL_NAME.Modelfile"
    echo "  - models/Modelfile.$MODEL_NAME"
    echo "  - $MODEL_NAME.Modelfile"
    echo "  - test-simple.Modelfile (for 'test' model)"
    echo "  - $MODEL_NAME"
    echo ""
    echo "Create a Modelfile in models/ folder with one of these names."
    exit 1
fi

log_success "Found Modelfile: $MODELFILE"

# Step 4: Check if model already exists
log_info "Checking if model '$MODEL_NAME' already exists..."
if docker compose exec -T ollama ollama list | grep -q "^$MODEL_NAME"; then
    log_warn "Model '$MODEL_NAME' already exists"
    echo ""
    read -p "Do you want to recreate it? [y/N] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Skipping model creation"
        exit 0
    fi

    log_info "Removing existing model..."
    docker compose exec -T ollama ollama rm "$MODEL_NAME" 2>/dev/null || true
fi

# Step 5: Copy Modelfile to Ollama container
log_info "Copying Modelfile to Ollama container..."
cat "$MODELFILE" | docker compose exec -T ollama sh -c "cat > /tmp/$MODEL_NAME.Modelfile"
log_success "Modelfile copied"

# Step 6: Create the model
log_info "Creating model '$MODEL_NAME' (this may take 1-2 minutes)..."
echo ""

if docker compose exec ollama ollama create "$MODEL_NAME" -f "/tmp/$MODEL_NAME.Modelfile"; then
    echo ""
    log_success "Model '$MODEL_NAME' created successfully!"

    # Step 7: Verify model exists
    log_info "Verifying model..."
    docker compose exec ollama ollama list

    # Step 8: Show model details
    echo ""
    log_info "Model details:"
    docker compose exec ollama ollama show "$MODEL_NAME" | head -20

    echo ""
    log_success "Done! Model '$MODEL_NAME' is ready to use"
    echo ""
    echo "Test it with:"
    echo "  docker compose exec ollama ollama run $MODEL_NAME 'Hallo!'"
    echo ""
else
    log_error "Failed to create model!"
    exit 1
fi
