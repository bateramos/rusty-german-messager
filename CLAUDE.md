# Claude Code Instructions for Rusty German Telegram Bot

## Project Overview

This is a **German learning companion bot** for Telegram, running in Docker containers on an Arduino UNO Q (4GB RAM). Users practice German conversation with an AI bot powered by Ollama (Llama 3.2), and receive weekly feedback reports on their progress.

## Architecture

**Containerized Stack:**
- **Container 1**: Ollama with Llama 3.2:3b (German LLM) - ~2.5GB RAM
- **Container 2**: ZeroClaw (official image: `ghcr.io/zeroclaw-labs/zeroclaw:latest`) - ~512MB RAM
- **Orchestration**: Docker Compose
- **Storage**: SQLite with encryption (Docker volume)
- **Networking**: Internal Docker bridge network

**Key Design Decisions:**
- Docker Compose for dev/prod parity
- **Official ZeroClaw Docker image** - no custom Rust code needed
- Configuration-driven setup via TOML files
- Telegram over WhatsApp for simplicity and zero cost
- Arduino UNO Q (4GB RAM) as target hardware
- Llama 3.2:3b model (optimized for 4GB constraint)

## Tech Stack

- **Bot Framework**: ZeroClaw (official Docker image) - Configuration-driven, no custom code
- **LLM**: Ollama with Llama 3.2:3b (German language)
- **Database**: SQLite with encryption (built into ZeroClaw)
- **Containers**: Docker + Docker Compose
- **Configuration**: TOML files
- **Platform**: Linux on Arduino UNO Q

## Project Phases

### Phase 0: Docker Infrastructure ✅ (COMPLETED)
- Docker Compose setup
- Ollama container configuration
- ZeroClaw container configuration
- Network and volume setup

### Phase 1: Basic Telegram Replies (CURRENT)
- Telegram bot responds to any message
- Simple acknowledgment replies
- 24-hour stability test

### Phase 2: German Responses
- Integrate Ollama for German generation
- Natural conversation in German
- Fallback error handling

### Phase 3: Conversation Memory
- Bot remembers conversation context
- Session management
- Context window optimization

### Phase 4: Secure Message Storage
- SQLite database with encryption
- Store all conversations
- Data retention policy

### Phase 5: Weekly Learning Reports
- Analyze conversation patterns
- Detect common mistakes
- Generate weekly feedback (Friday nights)
- Automated delivery via Telegram

## File Structure

```
rusty-german-messager/
├── docker-compose.yml           # Service orchestration
├── .env.example                 # Environment template
├── .env                         # Secrets (not in git)
├── Makefile                     # Common commands
├── CLAUDE.md                    # This file (instructions for Claude)
├── README.md                    # User-facing documentation
├── Tasks.md                     # Project roadmap
│
├── zeroclaw/
│   └── config.toml             # ZeroClaw configuration (Telegram, Ollama, etc.)
│
├── models/                     # Custom Ollama Modelfiles
│   ├── README.md               # Modelfile documentation
│   └── german-companion-v1     # Custom German learning model
│
├── scripts/
│   ├── deploy.sh               # Deployment script for Arduino
│   └── fix-docker-space.sh     # Docker space diagnostics
│
└── docs/                       # Detailed documentation
    ├── README.md               # Full project docs
    ├── DEPLOYMENT.md           # Arduino deployment guide
    ├── TROUBLESHOOTING.md      # Common issues and solutions
    ├── phase-0-docker-setup.md
    ├── phase-1-basic-telegram-reply.md
    ├── phase-2-german-responses.md
    ├── phase-3-conversation-memory.md
    ├── phase-4-message-storage.md
    └── phase-5-weekly-report.md
```

## Important Commands

```bash
# Docker Compose (Local)
docker compose up -d              # Start services
docker compose down               # Stop services
docker compose logs -f            # View logs
docker compose restart zeroclaw   # Restart bot

# Makefile shortcuts (Local)
make start          # Start everything
make stop           # Stop everything
make logs           # Follow logs
make status         # Resource usage
make pull-model     # Download Llama 3.2:3b

# Deployment to Arduino
make deploy ARDUINO_HOST=user@192.168.1.100              # Deploy with SSH keys
SSH_PASS=password make deploy ARDUINO_HOST=user@ip      # Deploy with password
make deploy REPLACE_MODEL=true ARDUINO_HOST=user@ip     # Deploy and replace models
./scripts/deploy.sh user@192.168.1.100                   # Deploy using script
./scripts/deploy.sh --replace-model user@192.168.1.100  # Deploy with model replacement

# Remote monitoring (Arduino)
ssh user@arduino-ip 'cd ~/german-bot && docker compose logs -f'
ssh user@arduino-ip 'cd ~/german-bot && docker compose ps'
ssh user@arduino-ip 'cd ~/german-bot && docker stats'

# Git workflow
git status          # Check changes
git add .           # Stage all changes
git commit -m "..."  # Commit with message
git log --oneline   # View history

# Cargo (if using Rust)
cargo build         # Build project
cargo test          # Run tests
cargo check         # Quick check
```

## Development Guidelines

### Git Commit Strategy
**IMPORTANT: Commit frequently and after every significant change!**

Commit after:
- ✅ Completing a feature or task
- ✅ Making configuration changes
- ✅ Writing documentation
- ✅ Before switching focus to another task
- ✅ At the end of each work session
- ✅ After fixing bugs
- ✅ Before potentially breaking changes

**Good commit messages:**
```
feat: add Ollama integration to ZeroClaw config
fix: correct memory limits in docker-compose
docs: update Phase 1 with Docker instructions
chore: initialize cargo project structure
refactor: extract Ollama client into module
test: add integration tests for Telegram bot
```

**Commit message format:**
- `feat:` - New features
- `fix:` - Bug fixes
- `docs:` - Documentation changes
- `chore:` - Maintenance tasks
- `refactor:` - Code restructuring
- `test:` - Adding/updating tests
- `style:` - Formatting, no code change

### When Working on This Project

1. **Always check current phase**: Review Tasks.md and current phase docs
2. **Read relevant documentation**: Check docs/ before making changes
3. **Test in Docker**: Use `docker compose` for all testing
4. **Commit regularly**: After each meaningful change
5. **Update documentation**: Keep docs in sync with code
6. **Resource awareness**: Remember 4GB RAM limit
7. **Check logs**: Use `docker compose logs` for debugging

### Configuration Files

**Environment Variables (.env):**
- `TELEGRAM_BOT_TOKEN` - From @BotFather (for Bot API)
- `PROVIDER` - Set to "ollama" for local LLM
- `ZEROCLAW_MODEL` - Model name: "llama3.2:3b"
- `ZEROCLAW_ALLOW_PUBLIC_BIND` - Set to "true" for testing

**Note**: We have MTProto API credentials, but starting with Bot API for simplicity.
See [docs/TELEGRAM_API_GUIDE.md](docs/TELEGRAM_API_GUIDE.md) for details.

**ZeroClaw Config (zeroclaw/config.toml):**
- `default_provider` - Custom Ollama endpoint: "custom:http://ollama:11434"
- `default_model` - Model: "llama3.2:3b"
- `system_prompt` - German conversation instructions
- `[channels_config.telegram]` - Telegram bot configuration
- `[memory]` - SQLite backend for conversation history
- `message_timeout_secs` - Set to 300 for local LLM inference time

### Resource Constraints

**Arduino UNO Q (4GB RAM):**
- Ollama: 2-3GB (strict limit)
- ZeroClaw: 256-512MB
- System: ~500MB
- **Total usage target: < 3.5GB**

**Model Selection:**
- ✅ `llama3.2:3b` - Recommended (2GB)
- ⚠️ `llama3.2:1b` - Fallback if memory issues
- ❌ `llama3.2:7b` - Too large (4GB+)

### Testing Strategy

**Phase 1 Tests:**
```bash
# 1. Start services
docker compose up -d

# 2. Check logs
docker compose logs -f zeroclaw

# 3. Test on Telegram
# Send: /start
# Send: "Hello"
# Expect: Response from bot

# 4. Monitor resources
docker stats
```

**Phase 2 Tests:**
```bash
# Test Ollama
docker compose exec ollama ollama run llama3.2:3b "Hallo, wie geht es dir?"

# Test German responses
# Send: "Guten Morgen!"
# Expect: German reply

# Test English handling
# Send: "Hello"
# Expect: German reply (not English)
```

## Common Issues & Solutions

### Out of Memory
```bash
# Use smaller model
docker compose exec ollama ollama pull llama3.2:1b

# Update config.toml to use llama3.2:1b
# Restart: docker compose restart
```

### Bot Not Responding
```bash
# Check ZeroClaw logs
docker compose logs zeroclaw

# Verify token
docker compose exec zeroclaw env | grep TELEGRAM_BOT_TOKEN

# Test Telegram API
curl https://api.telegram.org/bot<TOKEN>/getMe
```

### Ollama Connection Failed
```bash
# Check Ollama health
docker compose exec ollama curl http://localhost:11434/api/tags

# Verify network
docker compose exec zeroclaw ping ollama

# Check OLLAMA_HOST
docker compose exec zeroclaw env | grep OLLAMA
```

## Code Style Preferences

- **Rust**: Follow `rustfmt` defaults
- **TOML**: 2-space indentation
- **Markdown**: 80-character line width (flexible)
- **Comments**: Explain *why*, not *what*
- **Error handling**: Always handle errors explicitly
- **Logging**: Use structured logging (JSON format in production)

## Security Considerations

- Never commit `.env` file (contains secrets)
- Use encrypted SQLite for conversation storage
- Implement message retention policy (90 days default)
- No logging of message contents in production
- Secure key management for encryption

## Useful References

- [Telegram Bot API](https://core.telegram.org/bots/api)
- [ZeroClaw Docs](https://zeroclaw.bot/)
- [Ollama API](https://github.com/ollama/ollama/blob/main/docs/api.md)
- [Docker Compose Spec](https://docs.docker.com/compose/compose-file/)
- [Rust Async Book](https://rust-lang.github.io/async-book/)

## Current Status

**Phase**: Phase 2 (German Responses) - ✅ WORKING!
**Next**: Phase 3 (Conversation Memory)

**Completed Phases:**
- ✅ **Phase 0**: Docker Infrastructure - OPERATIONAL
- ✅ **Phase 1**: Basic Telegram Replies - WORKING
- ✅ **Phase 2**: German Responses with Ollama - WORKING

**What's Working:**
- ✅ Docker Compose stack running successfully
- ✅ Ollama container serving `llama3.2:1b` model
- ✅ ZeroClaw container connected to Telegram
- ✅ Telegram bot responding to messages
- ✅ LLM integration functional - German conversations working
- ✅ Network connectivity verified (zeroclaw ↔ ollama:11434)
- ✅ German system prompt configured and active
- ✅ Deployment script with automatic model warmup

**Docker Stack Status:**
- **Ollama**: Running with `llama3.2:1b` model (2GB RAM usage)
- **ZeroClaw**: Running with Telegram bot configured
- **Network**: `german-bot-network` (internal bridge)
- **Memory Limits**: Ollama (3GB max), ZeroClaw (32MB max)
- **API Connection**: `http://ollama:11434` - verified working
- **Status**: Bot is live and chatting in German!

**Next Steps (Phase 3: Conversation Memory):**
- [ ] Implement conversation context retention
- [ ] Test multi-turn conversations with context
- [ ] Configure session management
- [ ] Optimize context window for memory constraints
- [ ] Test memory persistence across restarts

## Working with Claude Code

When working on this project:

1. **Check context**: Read this CLAUDE.md first
2. **Review phase docs**: Check docs/phase-X-*.md for current phase
3. **Make changes**: Implement feature/fix
4. **Test locally**: Use `docker compose up -d` and test
5. **Commit**: `git add . && git commit -m "feat: description"`
6. **Update docs**: Keep CLAUDE.md and other docs current
7. **Verify**: Check logs and resource usage

**Remember: Commit early, commit often!**

---

Last updated: 2026-02-20
Project version: 0.2.0-alpha
Current phase: Phase 2 COMPLETE ✅ - German conversation working!
Docker stack: Operational with Ollama (llama3.2:1b) + ZeroClaw (official image)
Status: Bot is live and chatting in German via Telegram
