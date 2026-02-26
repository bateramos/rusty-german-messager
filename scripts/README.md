# Scripts

Utility scripts for deploying and managing the German Telegram Bot.

## build-model.sh

Build custom Ollama models from Modelfiles. Reads model name from `.env` or command line.

### Usage

```bash
# Build model specified in .env (OLLAMA_MODEL=test)
./scripts/build-model.sh

# Build specific model by name
./scripts/build-model.sh test

# Or use Makefile
make build-model
```

### What It Does

1. ✅ Checks if Ollama container is running
2. ✅ Reads model name from `.env` or argument
3. ✅ Searches for Modelfile
4. ✅ Asks to recreate if model exists
5. ✅ Copies Modelfile to Ollama container
6. ✅ Creates model with `ollama create`
7. ✅ Verifies and shows model details

### Modelfile Search Order

Searches for Modelfiles in this order:

1. `models/$MODEL_NAME` (e.g., `models/test`)
2. `models/$MODEL_NAME.Modelfile` (e.g., `models/test.Modelfile`)
3. `models/Modelfile.$MODEL_NAME` (e.g., `models/Modelfile.test`)

### Requirements

- Ollama container must be running (`docker compose up -d ollama`)
- Modelfile must exist

### Example

```bash
$ make build-model
[INFO] Checking if Ollama is running...
[SUCCESS] Ollama is running
[INFO] Using model from .env: test
[SUCCESS] Found Modelfile: test-simple.Modelfile
[INFO] Creating model 'test' (this may take 1-2 minutes)...
[SUCCESS] Model 'test' created successfully!

Test it with:
  docker compose exec ollama ollama run test 'Hallo!'
```

---

## deploy.sh

Automated deployment script for pushing the German Telegram Bot to Arduino UNO Q via SSH.

### Usage

```bash
# Method 1: Direct execution
./scripts/deploy.sh user@192.168.1.100

# Method 2: Using Make
make deploy ARDUINO_HOST=user@192.168.1.100

# Method 3: Environment variable
export ARDUINO_HOST=user@192.168.1.100
./scripts/deploy.sh
# or
make deploy

# Method 4: With SSH password (requires sshpass)
SSH_PASS=yourpassword ./scripts/deploy.sh user@192.168.1.100

# Method 5: Using environment variables for both
export ARDUINO_HOST=user@192.168.1.100
export SSH_PASS=yourpassword
./scripts/deploy.sh
```

### What It Does

1. Tests SSH connection to Arduino
2. Verifies Docker is installed on Arduino
3. Creates deployment directory (`~/german-bot`)
4. Syncs files via rsync:
5. Pulls Docker images
6. Downloads Ollama model (prompts if not found)
7. Starts Docker Compose services
8. Shows status and logs

### Requirements

**On your machine:**
- SSH client
- rsync
- Network access to Arduino

**On Arduino:**
- Linux OS
- SSH server running
- Docker + Docker Compose installed
- rsync (recommended, auto-installed if missing)
- 4GB+ RAM
- 10GB+ free disk space

**Note:** If rsync is not available on Arduino and cannot be installed, the script automatically falls back to tar+ssh method.

### Environment Variables

- `ARDUINO_HOST` - SSH connection string (e.g., `user@192.168.1.100`)
- `SSH_PASS` - SSH password (optional, requires `sshpass` installed)
- `DEPLOY_DIR` - Remote directory (default: `~/german-bot`)

### SSH Password Support

If you don't have SSH keys set up, you can use password authentication:

**Install sshpass first:**
```bash
# Ubuntu/Debian
sudo apt-get install sshpass

# macOS (using Homebrew)
brew install hudochenkov/sshpass/sshpass

# Fedora/RHEL
sudo dnf install sshpass
```

**Then deploy with password:**
```bash
SSH_PASS=yourpassword make deploy ARDUINO_HOST=user@192.168.1.100
```

**Security Note:** Using passwords in environment variables is less secure than SSH keys. For production use, set up SSH key authentication:
```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
ssh-copy-id user@arduino-ip
```

### Examples

```bash
# Deploy with custom directory
DEPLOY_DIR=/opt/german-bot ./scripts/deploy.sh user@arduino-ip

# Deploy and follow logs
./scripts/deploy.sh user@arduino-ip && \
  ssh user@arduino-ip 'cd ~/german-bot && docker compose logs -f'
```

### Troubleshooting

See [DEPLOYMENT.md](../docs/DEPLOYMENT.md) for detailed troubleshooting guide.
