# Custom Ollama Models

This directory contains Modelfiles for creating custom Ollama models tailored for German learning.

## What is a Modelfile?

A Modelfile is like a Dockerfile but for LLMs. It defines:
- Base model to use
- Parameters (temperature, context length, etc.)
- System prompt
- Custom behaviors

## How It Works

1. **Create a Modelfile** - Add a file with your desired configuration
2. **Deploy** - The deployment script automatically creates models from all Modelfiles
3. **Use** - Reference the model name (filename) in your bot configuration

## File Format

Each file in this directory becomes a model. The **filename is the model name**.

Example: `german-companion-v1` creates a model called `german-companion-v1`

```modelfile
FROM llama3.2:1b

# Parameters
PARAMETER temperature 0.7
PARAMETER num_ctx 4096

# System prompt
SYSTEM """Your system prompt here..."""
```

## Available Parameters

```
PARAMETER temperature 0.7        # Creativity (0.0-1.0)
PARAMETER top_p 0.9             # Nucleus sampling
PARAMETER top_k 40              # Token selection pool
PARAMETER num_ctx 4096          # Context window size
PARAMETER num_thread 4          # CPU threads to use
PARAMETER repeat_penalty 1.1    # Penalize repetition
PARAMETER num_predict 128       # Max tokens to generate
```

## Deployment

### Automatic Deployment

Models are created automatically during deployment:

```bash
# Deploy and create models from Modelfiles
make deploy ARDUINO_HOST=user@arduino-ip

# Force recreation of existing models
./scripts/deploy.sh --replace-model user@arduino-ip
```

### Manual Creation (on Arduino)

```bash
# SSH to Arduino
ssh user@arduino-ip
cd ~/german-bot

# Create model from Modelfile
docker compose exec ollama ollama create german-companion-v1 -f models/german-companion-v1

# List models
docker compose exec ollama ollama list

# Test model
docker compose exec ollama ollama run german-companion-v1 'Hallo!'
```

## Using Custom Models

### In ZeroClaw Config

Update `zeroclaw/config.toml`:

```toml
default_model = "german-companion-v1"
```

### Testing Models

```bash
# Test on Arduino
docker compose exec ollama ollama run german-companion-v1 'Guten Morgen!'

# Compare with base model
docker compose exec ollama ollama run llama3.2:1b 'Guten Morgen!'
```

## Example Modelfiles

### Strict German Teacher

Create `models/german-teacher-strict`:

```modelfile
FROM llama3.2:1b

PARAMETER temperature 0.5
PARAMETER num_ctx 2048

SYSTEM """Du bist ein strenger aber fairer Deutschlehrer.
- Korrigiere IMMER Fehler
- Erkläre Grammatikregeln
- Gib Beispiele für korrekte Verwendung
- Bleibe professionell und sachlich"""
```

### Casual Conversation

Create `models/german-casual`:

```modelfile
FROM llama3.2:1b

PARAMETER temperature 0.9
PARAMETER num_ctx 4096

SYSTEM """Du bist ein lockerer deutscher Kumpel.
- Verwende Umgangssprache
- Sei witzig und entspannt
- Nutze moderne Ausdrücke
- Rede wie ein echter Freund"""
```

## Model Management

### Replace/Update Models

If you modify a Modelfile:

```bash
# Option 1: Use --replace-model flag
./scripts/deploy.sh --replace-model user@arduino-ip

# Option 2: Manually remove and recreate
ssh user@arduino-ip
cd ~/german-bot
docker compose exec ollama ollama rm german-companion-v1
docker compose exec ollama ollama create german-companion-v1 -f models/german-companion-v1
```

### Delete Models

```bash
# On Arduino
docker compose exec ollama ollama rm model-name

# List remaining models
docker compose exec ollama ollama list
```

### Check Model Details

```bash
# Show model information
docker compose exec ollama ollama show german-companion-v1

# View Modelfile
cat models/german-companion-v1
```

## Deployment Workflow

```
Local Machine                    Arduino
─────────────                   ─────────
models/
  german-companion-v1    ──sync──>   models/
                                      german-companion-v1
                                          │
                                          ▼
                                   ollama create
                                          │
                                          ▼
                                   Model Available
                                          │
                                          ▼
                                   ZeroClaw uses it
```

## Tips

### 1. Test Locally First

```bash
# Create and test on your dev machine
docker compose exec ollama ollama create test-model -f models/german-companion-v1
docker compose exec ollama ollama run test-model 'Test message'

# If good, deploy to Arduino
make deploy ARDUINO_HOST=user@arduino-ip
```

### 2. Version Your Models

Use version numbers in filenames:
- `german-companion-v1`
- `german-companion-v2`
- `german-companion-v3`

### 3. Keep Base Model Small

For 4GB RAM Arduino:
- ✅ `llama3.2:1b` - 1GB (recommended)
- ⚠️ `llama3.2:3b` - 2GB (tight)
- ❌ `llama3.2:7b` - 4GB+ (too large)

### 4. Tune Parameters

- **Lower temperature** (0.3-0.5) for factual/consistent responses
- **Higher temperature** (0.8-1.0) for creative/varied responses
- **Larger context** (4096+) for longer conversations (uses more RAM)

## Troubleshooting

### Model Creation Fails

```bash
# Check Ollama logs
docker compose logs ollama

# Verify Modelfile syntax
cat models/your-model

# Try creating manually
docker compose exec ollama ollama create your-model -f models/your-model
```

### Model Not Found

```bash
# List available models
docker compose exec ollama ollama list

# Verify model was created
docker compose ps
docker compose logs ollama | grep "creating model"
```

### Out of Memory

```bash
# Use smaller base model
# Change: FROM llama3.2:3b
# To: FROM llama3.2:1b

# Reduce context window
PARAMETER num_ctx 2048  # Instead of 4096
```

## Resources

- [Ollama Modelfile Documentation](https://github.com/ollama/ollama/blob/main/docs/modelfile.md)
- [Ollama Parameters](https://github.com/ollama/ollama/blob/main/docs/modelfile.md#parameter)
- [Available Base Models](https://ollama.ai/library)

---

**Current Models:**
- `german-companion-v1` - Friendly German conversation partner
