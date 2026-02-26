# Deployment Guide - Arduino UNO Q

This guide covers deploying the German Telegram Bot to your Arduino UNO Q via SSH.

## Prerequisites

### On Your Development Machine
- Git repository cloned
- SSH client installed
- Network access to Arduino

### On Arduino UNO Q
- Linux OS installed (Ubuntu, Armbian, etc.)
- SSH server running
- Docker and Docker Compose installed
- rsync (recommended, will be auto-installed if missing)
- Network connectivity
- At least 4GB RAM available
- 10GB+ free disk space

## Quick Deploy

### Option 1: Using Make (Recommended)

```bash
# From project root
make deploy ARDUINO_HOST=user@arduino-ip

# Example:
make deploy ARDUINO_HOST=user@192.168.1.100
```

### Option 2: Using Script Directly

```bash
# From project root
./scripts/deploy.sh user@arduino-ip

# Example:
./scripts/deploy.sh user@192.168.1.100
```

### Option 3: Using Environment Variable

```bash
# Set once
export ARDUINO_HOST=user@192.168.1.100

# Deploy anytime
make deploy
# or
./scripts/deploy.sh
```

### Option 4: With SSH Password

If you don't have SSH keys set up, you can use password authentication:

**First, install sshpass:**
```bash
# Ubuntu/Debian
sudo apt-get install sshpass

# macOS
brew install hudochenkov/sshpass/sshpass

# Fedora/RHEL
sudo dnf install sshpass
```

**Then deploy with password:**
```bash
# One-time deployment
SSH_PASS=yourpassword make deploy ARDUINO_HOST=user@192.168.1.100

# Or set environment variables
export ARDUINO_HOST=user@192.168.1.100
export SSH_PASS=yourpassword
make deploy
```

**Security Note:** Password authentication is less secure than SSH keys. For better security:
```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
ssh-copy-id user@arduino-ip
# Then you won't need SSH_PASS anymore
```

## What the Deploy Script Does

1. ✅ Tests SSH connection to Arduino
2. ✅ Verifies Docker is installed
3. ✅ Creates deployment directory (`~/german-bot`)
4. ✅ Syncs necessary files via rsync:
5. ✅ Pulls Docker images
6. ✅ Downloads Ollama model (if needed)
7. ✅ Starts Docker Compose services
8. ✅ Warms up the model (first inference pre-loads it into memory) _WIP_
9. ✅ Shows service status and logs

## First-Time Setup

### 1. Ensure SSH Access

Test SSH connection first:
```bash
ssh user@arduino-ip
```

If password is required every time, set up SSH keys:
```bash
# On your dev machine
ssh-keygen -t ed25519 -C "your_email@example.com"
ssh-copy-id user@arduino-ip

# Test passwordless login
ssh user@arduino-ip
```

### 2. Install Docker on Arduino (if needed)

```bash
# SSH into Arduino
ssh user@arduino-ip

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Add user to docker group (avoid sudo)
sudo usermod -aG docker $USER

# Log out and back in for group to take effect
exit
ssh user@arduino-ip

# Verify Docker
docker --version
docker compose version
```

### 3. Run First Deployment

```bash
# From your dev machine
make deploy ARDUINO_HOST=user@arduino-ip
```

The script will:
- Sync all files
- Create `.env` from template (you'll need to add bot token)
- Download Ollama model (~1GB, 5-15 minutes)
- Start services

### 4. Configure Bot Token (if needed)

Since the bot token is already in `zeroclaw/config.toml`, you don't need to configure `.env` unless you want to override it.

If you prefer using `.env`:
```bash
ssh user@arduino-ip
cd ~/german-bot
vim .env
# Add: TELEGRAM_BOT_TOKEN=your_token_here
docker compose restart zeroclaw
```

## Monitoring on Arduino

### Via SSH Commands

```bash
# SSH into Arduino
ssh user@arduino-ip
cd ~/german-bot

# View logs
docker compose logs -f

# Check status
docker compose ps

# Check resource usage
docker stats

# Restart services
docker compose restart
```

### Using Makefile (on Arduino)

```bash
ssh user@arduino-ip
cd ~/german-bot

make logs        # Follow logs
make status      # Show status and resources
make restart     # Restart services
make stop        # Stop services
make start       # Start services
```

## Remote Monitoring (from dev machine)

Monitor without SSHing in:

```bash
# View logs remotely
ssh user@arduino-ip 'cd ~/german-bot && docker compose logs --tail=50'

# Check status remotely
ssh user@arduino-ip 'cd ~/german-bot && docker compose ps'

# Check resource usage
ssh user@arduino-ip 'cd ~/german-bot && docker stats --no-stream'

# Restart services remotely
ssh user@arduino-ip 'cd ~/german-bot && docker compose restart'
```

## Troubleshooting

### Rsync Not Found on Local Machine

```bash
# Install rsync on your dev machine
# Ubuntu/Debian:
sudo apt install rsync

# macOS:
brew install rsync
```

### Model Download Fails

```bash
# Manually download model on Arduino
ssh user@arduino-ip
cd ~/german-bot
docker compose exec ollama ollama pull llama3.2:3b
```

### Services Won't Start

```bash
# Check logs
ssh user@arduino-ip
cd ~/german-bot
docker compose logs

# Check resource usage
free -h
docker stats

# Try restarting
docker compose restart
```

## Automation

### For 4GB RAM Arduino

**Using llama3.2:1b (recommended):**
- RAM usage: ~1.5GB
- Response time: 2-5 seconds
- Quality: Good for conversation

**Using llama3.2:3b (if RAM permits):**
- RAM usage: ~2.5GB
- Response time: 3-8 seconds
- Quality: Better responses

**Memory monitoring:**
```bash
ssh user@arduino-ip
watch -n 2 'free -h && echo && docker stats --no-stream'
```
