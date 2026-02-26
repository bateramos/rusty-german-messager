# Development Workflow

Modern Docker Compose development workflow for rusty-bot.

## Quick Reference

```bash
# 🏗️ After code changes
docker compose up --build -d

# 📦 After dependency changes (Cargo.toml)
docker compose build --no-cache rusty-bot
docker compose up -d

# 📊 View logs
docker compose logs -f rusty-bot

# 🔄 Restart without rebuild
docker compose restart rusty-bot

# 🧹 Clean rebuild
docker compose build --no-cache
docker compose up -d
```

## Build Performance

### Optimized Dockerfile Layers

Our Dockerfile uses **layer caching** for fast rebuilds:

```
Layer 1: Base image + build tools (rarely changes) ← CACHED
Layer 2: Cargo.toml + dependencies  (rare changes) ← CACHED
Layer 3: Source code                (frequent)     ← REBUILT
Layer 4: Runtime image              (never changes)← CACHED
```

**Performance:**
- ⚡ **First build**: ~3-5 minutes (downloads everything)
- ⚡ **Code-only change**: ~30-60 seconds (only recompiles your code)
- ⚡ **Dependency change**: ~2-4 minutes (recompiles dependencies + code)

### When to Use Each Command

| Scenario | Command | Build Time |
|----------|---------|------------|
| Changed `src/main.rs` | `docker compose up --build` | ~30-60s |
| Added dependency in `Cargo.toml` | `docker compose build --no-cache rusty-bot` | ~2-4min |
| Dockerfile edited | `docker compose build --no-cache` | ~3-5min |
| No changes, just restart | `docker compose restart rusty-bot` | ~5s |

## Development Loop

### 1. **Code → Build → Test**

```bash
# Edit src/main.rs
vim rusty-bot/src/main.rs

# Rebuild and restart (fast!)
docker compose up --build -d

# Watch logs
docker compose logs -f rusty-bot

# Test on Telegram
# ... send messages to bot ...
```

### 2. **Add Dependency**

```bash
# Edit Cargo.toml
vim rusty-bot/Cargo.toml

# Clean rebuild (needed for new deps)
docker compose build --no-cache rusty-bot
docker compose up -d
```

### 3. **Debug Issues**

```bash
# View last 50 log lines
docker compose logs --tail 50 rusty-bot

# Follow logs in real-time
docker compose logs -f rusty-bot

# Check container status
docker compose ps

# Shell into container (if needed)
docker compose exec rusty-bot sh
```

## Multi-Stage Build Explained

```dockerfile
# STAGE 1: Build (big image with Rust compiler)
FROM rust:nightly-slim AS builder
COPY Cargo.toml .
RUN cargo build --release    # ← Compiles everything

# STAGE 2: Runtime (tiny image, just the binary)
FROM debian:bookworm-slim
COPY --from=builder /app/target/release/bot .
CMD ["./bot"]
```

**Benefits:**
- ✅ Final image is **small** (~100MB vs ~2GB)
- ✅ No Rust compiler in production
- ✅ Faster deployments (less to upload)
- ✅ More secure (less attack surface)

## Cache Invalidation

Docker rebuilds layers when files change:

```
Cargo.toml changed?
  └─> Invalidates: dependency layer + source layer

src/main.rs changed?
  └─> Invalidates: source layer only (fast!)

Dockerfile changed?
  └─> Invalidates: everything (full rebuild)
```

## Best Practices

### ✅ DO

- Use `docker compose up --build` for daily development
- Commit `Cargo.lock` to git (reproducible builds)
- Use `--no-cache` when adding new dependencies
- Watch logs during development
- Test locally before deploying to Arduino

### ❌ DON'T

- Don't use `--no-cache` for every build (wastes time)
- Don't edit files inside the container (changes are lost)
- Don't skip testing after dependency changes
- Don't forget to restart after code changes

## Troubleshooting

### Build Fails

```bash
# Clean everything and rebuild
docker compose down
docker compose build --no-cache
docker compose up -d
```

### "No space left on device"

```bash
# Clean unused Docker data
docker system prune -a
```

### Changes Not Appearing

```bash
# Ensure you're rebuilding
docker compose up --build -d

# Verify new code is running
docker compose logs --tail 20 rusty-bot
```

### Slow Builds

```bash
# Check if cache is being used
docker compose build rusty-bot 2>&1 | grep CACHED

# Should see:
# => CACHED [builder 2/6] WORKDIR /app
# => CACHED [builder 3/6] RUN apt-get update...
# => CACHED [builder 4/6] COPY Cargo.toml...
```

## Advanced: Local Development (Optional)

For even faster iteration, run locally without Docker:

```bash
cd rusty-bot

# Set environment variables
export TELEGRAM_BOT_TOKEN="your_token"
export OLLAMA_URL="http://localhost:11434"
export OLLAMA_MODEL="llama3.2:1b"
export MAX_WINDOW_SIZE="10"
export MEMORY_PATH="./dev_memory.json"
export RUST_LOG="info"

# Run directly
cargo run

# Or install and run
cargo install --path .
german-telegram-bot
```

**Pros:**
- ⚡ Instant rebuilds (no Docker overhead)
- 🐛 Better debugging with native tools

**Cons:**
- 📦 Need local Ollama running
- 🔧 Manual environment setup
- 🚫 Not identical to production

---

**Recommended**: Use Docker for development to match production environment exactly.
