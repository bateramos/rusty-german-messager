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
┌─────────┐      ┌────────────┐      ┌─────────┐
│ Telegram│─────▶│ rusty-bot  │─────▶│ Ollama  │
│  User   │◀─────│ (teloxide) │◀─────│ (LLM)   │
└─────────┘      └────────────┘      └─────────┘
                      5MB             2.5GB
```

## Requirements

- Docker Compose 2.20+
- Telegram account

## Development Phases

- [x] **Phase 0**: Docker infrastructure setup
- [x] **Phase 1**: Basic Telegram replies
- [x] **Phase 2**: German responses with Ollama
- [x] **Phase 3**: Conversation memory
- [ ] **Phase 4**: Multi-language support
- [ ] **Phase 5**: Secure message storage
- [ ] **Phase 6**: Weekly/daily learning reports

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
