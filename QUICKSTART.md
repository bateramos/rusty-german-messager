# Quick Start Guide - Rusty Bot

Get your minimal Telegram bot running in 5 minutes.

## Prerequisites

- Docker and Docker Compose installed
- Telegram bot token (get from @BotFather)
- 4GB RAM available

## Step 1: Configure Environment

```bash
# Copy environment template
cp .env.example .env

# Edit .env and add your bot token
nano .env  # or use your favorite editor
```

Set `TELEGRAM_BOT_TOKEN` to your actual token from @BotFather.

## Step 2: Build and Start

```bash
# Build the custom bot
make build

# Start everything
make start

# Watch the logs
make logs
```

## Step 3: Pull Ollama Model

```bash
# Download llama3.2:1b (first time only, ~1.3GB)
make pull-model
```

This will take 3-10 minutes depending on your internet speed.

## Step 4: Test the Bot

1. Open Telegram
2. Find your bot (the username you gave @BotFather)
3. Send: `Hallo!`

You should get a response in German! 🎉

**No commands needed** - just start chatting naturally!

## Monitoring

```bash
# View logs (Ctrl+C to exit)
make logs

# Check resource usage
make status

# See what's running
docker compose ps
```

## Debugging

### Check Ollama is Working

```bash
# Test Ollama directly
docker compose exec ollama ollama run llama3.2:1b "Hallo, wie geht es dir?"
```

### Check Bot Logs

```bash
# Last 50 lines
docker compose logs --tail 50 rusty-bot

# Follow in real-time
docker compose logs -f rusty-bot
```

### Verify Environment

```bash
# Check bot has token
docker compose exec rusty-bot env | grep TELEGRAM

# Check Ollama URL
docker compose exec rusty-bot env | grep OLLAMA
```

## What You Should See in Logs

**Ollama:**
```
ollama    | listening on 0.0.0.0:11434
```

**rusty-bot:**
```
rusty-bot | Starting German Telegram Bot...
rusty-bot | Bot initialized successfully
rusty-bot | Starting message handler...
```

When you send a message:
```
rusty-bot | Received message from user 12345: Hallo!
rusty-bot | Calling Ollama at http://ollama:11434 with model llama3.2:1b
rusty-bot | Prompt: Hallo!
rusty-bot | Ollama response: Hallo! Wie geht es dir?
rusty-bot | Sending response to user 12345: Hallo! Wie geht es dir?
```

**Full transparency - you see exactly what's sent and received!**

## Common Issues

### Bot doesn't respond

1. Check logs: `make logs`
2. Verify token: `docker compose exec rusty-bot env | grep TELEGRAM_BOT_TOKEN`
3. Test Telegram API: `curl https://api.telegram.org/bot<YOUR_TOKEN>/getMe`

### "Connection refused" to Ollama

1. Check Ollama is running: `docker compose ps`
2. Wait for Ollama health check: `docker compose logs ollama`
3. Test connection: `docker compose exec rusty-bot ping ollama`

### Out of memory

1. Check usage: `docker stats`
2. Use smaller model: Edit `docker-compose.yml` and `.env` to use `llama3.2:1b` instead of `3b`
3. Restart: `make restart`

## Next Steps

Once it's working:

1. **Test different prompts** - See how Ollama responds
2. **Monitor resource usage** - Make sure it fits in 4GB
3. **Check response quality** - Compare direct Ollama vs through bot
4. **Optimize prompts** - Now you can see exactly what's sent!

## Stopping

```bash
# Stop services (preserves Ollama models)
make stop

# Clean everything (removes models too!)
make clean
```

## Architecture

```
┌─────────┐      ┌────────────┐      ┌─────────┐
│ Telegram│─────▶│ rusty-bot  │─────▶│ Ollama  │
│  User   │◀─────│ (teloxide) │◀─────│ (LLM)   │
└─────────┘      └────────────┘      └─────────┘
                      5MB             2.5GB
```

**No middleware. No hidden layers. Maximum transparency.**

---

Need help? Check the logs first: `make logs`
