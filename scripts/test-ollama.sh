#!/bin/bash
# Test Ollama connection and German generation

set -e

echo "🔍 Testing Ollama connection..."

# Check if Ollama container is running
if ! docker compose ps | grep -q "german-bot-ollama.*Up"; then
    echo "❌ Ollama container is not running!"
    echo "Start it with: docker compose up -d ollama"
    exit 1
fi

echo "✓ Ollama container is running"

# Test Ollama health endpoint
echo ""
echo "🔍 Testing Ollama health endpoint..."
if docker compose exec ollama curl -f http://localhost:11434/api/tags > /dev/null 2>&1; then
    echo "✓ Ollama API is responding"
else
    echo "❌ Ollama API is not responding"
    exit 1
fi

# Check if model is downloaded
echo ""
echo "🔍 Checking for Llama 3.2 model..."
if docker compose exec ollama ollama list | grep -q "llama3.2"; then
    echo "✓ Llama 3.2 model is available"
else
    echo "⚠️  Llama 3.2 model not found"
    echo "Download it with: docker compose exec ollama ollama pull llama3.2:3b"
    exit 1
fi

# Test German generation
echo ""
echo "🇩🇪 Testing German generation..."
RESPONSE=$(docker compose exec -T ollama ollama run llama3.2:3b "Hallo, wie geht es dir?" 2>/dev/null | head -5)

if [ -n "$RESPONSE" ]; then
    echo "✓ German generation successful!"
    echo ""
    echo "Response:"
    echo "$RESPONSE"
else
    echo "❌ German generation failed"
    exit 1
fi

echo ""
echo "✅ All tests passed!"
