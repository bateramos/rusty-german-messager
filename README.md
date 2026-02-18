# Rusty German Telegram Bot 🇩🇪🤖

A containerized German learning companion bot for Telegram, powered by Ollama and ZeroClaw.

## Quick Start (5 minutes!)

```bash
# 1. Create Telegram bot (@BotFather)
# 2. Configure environment
cp .env.example .env
nano .env  # Add your TELEGRAM_BOT_TOKEN

# 3. Start services
docker compose up -d

# 4. Pull German model
docker compose exec ollama ollama pull llama3.2:3b

# 5. Check logs
docker compose logs -f

# 6. Test your bot on Telegram!
```

## Architecture

```
┌────────────────────────────────────┐
│  Arduino UNO Q (4GB RAM)           │
│                                    │
│  ┌──────────────────────────────┐ │
│  │   Docker Compose             │ │
│  │                              │ │
│  │  ┌────────┐    ┌──────────┐ │ │
│  │  │Ollama  │←───│ZeroClaw  │ │ │
│  │  │Llama3.2│    │Telegram  │ │ │
│  │  └────────┘    └──────────┘ │ │
│  └──────────────────────────────┘ │
└────────────────────────────────────┘
         ↓
  [Telegram API]
```

## Features

- ✅ **Chat in German** - Practice German conversation
- ✅ **Context-aware** - Bot remembers conversation
- ✅ **Weekly reports** - Get learning feedback
- ✅ **Secure storage** - Encrypted SQLite database
- ✅ **Docker-based** - Easy deployment and updates
- ✅ **Resource optimized** - Runs on 4GB RAM

## Project Structure

```
.
├── docker-compose.yml      # Service orchestration
├── .env.example           # Environment template
├── zeroclaw/
│   ├── Dockerfile         # ZeroClaw container
│   └── config.toml        # Bot configuration
├── docs/
│   ├── README.md          # Full documentation
│   ├── phase-0-docker-setup.md
│   ├── phase-1-basic-telegram-reply.md
│   └── ...
└── README.md              # This file
```

## Requirements

- Arduino UNO Q (4GB RAM) or similar SBC
- Docker Engine 24.0+
- Docker Compose 2.20+
- Internet connection
- Telegram account

## Installation

See [Phase 0: Docker Setup](docs/phase-0-docker-setup.md) for detailed instructions.

## Common Commands

```bash
# Start services
docker compose up -d

# View logs
docker compose logs -f

# Restart bot
docker compose restart zeroclaw

# Stop everything
docker compose down

# Update images
docker compose pull && docker compose up -d
```

## Resource Usage

| Component | RAM Usage | Disk Space |
|-----------|-----------|------------|
| Ollama (Llama 3.2:3b) | ~2.5GB | ~2GB |
| ZeroClaw Bot | ~256MB | ~100MB |
| Docker Overhead | ~300MB | ~500MB |
| **Total** | **~3GB** | **~3GB** |

## Development Phases

- [x] **Phase 0**: Docker infrastructure setup
- [ ] **Phase 1**: Basic Telegram replies
- [ ] **Phase 2**: German responses with Ollama
- [ ] **Phase 3**: Conversation memory
- [ ] **Phase 4**: Secure message storage
- [ ] **Phase 5**: Weekly learning reports

## Documentation

Full documentation: [docs/README.md](docs/README.md)

## Configuration

### Environment Variables (.env)
```bash
TELEGRAM_BOT_TOKEN=your_token_here
```

### ZeroClaw Config (zeroclaw/config.toml)
- Telegram settings
- Ollama integration
- System prompts
- Storage configuration

## Troubleshooting

### Bot not responding?
```bash
docker compose logs zeroclaw
```

### Ollama issues?
```bash
docker compose logs ollama
docker compose exec ollama ollama list
```

### Out of memory?
```bash
docker stats
# Consider using llama3.2:1b instead
```

## Support

- 📖 [Full Documentation](docs/README.md)
- 🐛 [Report Issues](https://github.com/yourusername/rusty-german-messager/issues)
- 💬 [Telegram Bot API](https://core.telegram.org/bots/api)
- 🤖 [Ollama Models](https://ollama.ai/library)

## License

[Your License Here]

---

**Happy German Learning! Viel Erfolg! 🇩🇪**
