#!/bin/bash
# Setup script for Rusty German Messager

set -e

echo "🚀 Rusty German Messager - Setup Script"
echo ""

# Check Docker
echo "🔍 Checking Docker installation..."
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed!"
    echo "Install it with: curl -fsSL https://get.docker.com | sh"
    exit 1
fi
echo "✓ Docker is installed ($(docker --version))"

# Check Docker Compose
echo "🔍 Checking Docker Compose..."
if ! docker compose version &> /dev/null; then
    echo "❌ Docker Compose is not installed!"
    exit 1
fi
echo "✓ Docker Compose is installed ($(docker compose version))"

# Check .env file
echo ""
echo "🔍 Checking environment configuration..."
if [ ! -f .env ]; then
    echo "⚠️  .env file not found"
    echo "Creating from template..."
    cp .env.example .env
    echo "✓ Created .env file"
    echo ""
    echo "⚠️  IMPORTANT: Edit .env and add your TELEGRAM_BOT_TOKEN"
    echo "   1. Open Telegram and search for @BotFather"
    echo "   2. Send: /newbot"
    echo "   3. Follow instructions and copy the token"
    echo "   4. Edit .env: nano .env"
    echo ""
    read -p "Press Enter after you've added your token..."
fi

# Check if token is set
if grep -q "your_telegram_bot_token_here" .env; then
    echo "❌ Please set your TELEGRAM_BOT_TOKEN in .env file"
    exit 1
fi
echo "✓ Environment configured"

# Start Docker services
echo ""
echo "🐳 Starting Docker services..."
docker compose up -d

echo ""
echo "⏳ Waiting for Ollama to start (30 seconds)..."
sleep 30

# Pull model
echo ""
echo "📥 Downloading Llama 3.2:3b model (this may take 5-15 minutes)..."
docker compose exec ollama ollama pull llama3.2:3b

echo ""
echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Check logs: docker compose logs -f"
echo "  2. Test Ollama: ./scripts/test-ollama.sh"
echo "  3. Message your bot on Telegram!"
echo ""
echo "Useful commands:"
echo "  make start   - Start services"
echo "  make logs    - View logs"
echo "  make stop    - Stop services"
echo "  make status  - Check resource usage"
