# Rusty German Telegram Bot

A minimal, transparent Telegram bot that directly connects to Ollama for German language learning.

## Architecture

```
Telegram User → rusty-bot → Ollama (llama3.2:1b) → rusty-bot → Telegram User
```

**Key Features:**
- ✅ Direct Ollama API calls (no middleware)
- ✅ Full transparency - all requests/responses logged
- ✅ **Intelligent conversation memory** with automatic summarization
- ✅ **Grammar feedback** embedded in conversation history
- ✅ Persistent memory across restarts (JSON-based)
- ✅ Minimal dependencies
- ✅ Built with Rust + teloxide

## How It Works

1. User sends message to Telegram bot
2. Bot receives message via teloxide
3. Bot builds context from conversation history + summaries
4. Bot logs the exact prompt
5. Bot calls Ollama API at `http://ollama:11434/api/generate`
6. Bot logs the exact response
7. Bot saves message to memory and sends response back

**No commands needed. No menus. Just chat naturally.**

**Hidden commands:**
- `/clear` - Wipes conversation history (for debugging)
- `/tips` - Get grammar tips based on your conversation (or general C1 tips if no history)

## Environment Variables

```bash
TELEGRAM_BOT_TOKEN=<from @BotFather>   # Required
OLLAMA_URL=http://ollama:11434         # Default
OLLAMA_MODEL=llama3.2:1b               # Default
MAX_WINDOW_SIZE=10                     # Conversation window size
MEMORY_PATH=/data/conversation_memory.json  # Memory persistence
RUST_LOG=info                          # Logging level
```

## Development

```bash
# Build
cargo build

# Run locally (requires .env)
cargo run

# Build Docker image
docker build -t rusty-bot:latest .
```

## Logging

All interactions are logged at `info` level:
- Incoming messages from users
- Exact prompts sent to Ollama
- Exact responses from Ollama
- Outgoing messages to users
- Any errors

Set `RUST_LOG=debug` for more verbose output.

## Conversation Memory

The bot implements an intelligent windowed memory system:

- **Window**: Keeps last 10 messages (configurable)
- **Auto-summarization**: When full, summarizes old messages with grammar feedback
- **Persistence**: Saves to JSON, survives restarts
- **Multi-user**: Each user has independent memory
- **Commands**: `/clear` to reset history

See [MEMORY.md](MEMORY.md) for detailed documentation.

## Comparison with ZeroClaw

| Feature | ZeroClaw | rusty-bot |
|---------|----------|-----------|
| Prompt visibility | ❌ Hidden | ✅ Fully logged |
| Response consistency | ❌ Modified | ✅ Direct passthrough |
| Debugging | ❌ Opaque | ✅ Transparent |
| Conversation memory | ✅ Yes | ✅ **Yes (with summarization)** |
| Grammar feedback | ❓ Unknown | ✅ **Built into summaries** |
| Dependencies | Many | Minimal |
| Complexity | High | Low |

## Why This Exists

We tried ZeroClaw but faced a critical issue: responses from Ollama through ZeroClaw were different from direct Ollama calls. This made optimization and debugging impossible.

This bot eliminates that problem by being a simple, transparent proxy between Telegram and Ollama.
