# Build stage (using nightly for edition2024 support)
FROM rustlang/rust:nightly-slim AS builder

WORKDIR /app

# Install build dependencies
RUN apt-get update && apt-get install -y \
    pkg-config \
    libssl-dev \
    && rm -rf /var/lib/apt/lists/*

# ============================================
# LAYER 1: Cache dependencies separately
# ============================================
# Copy only dependency manifests first
COPY Cargo.toml Cargo.lock* ./

# Create dummy source to build dependencies
RUN mkdir src && \
    echo "fn main() {}" > src/main.rs

# Build dependencies only (this layer will be cached!)
RUN cargo build --release && \
    rm -rf src target/release/german-telegram-bot target/release/deps/german_telegram_bot*

# ============================================
# LAYER 2: Build actual application
# ============================================
# Now copy real source code
COPY src ./src
COPY res ./res
COPY build.rs ./build.rs

# Build the actual application
# Dependencies are already compiled and cached!
RUN cargo build --release

# ============================================
# Runtime stage
# ============================================
FROM debian:bookworm-slim

WORKDIR /app

# Install runtime dependencies
RUN apt-get update && apt-get install -y \
    ca-certificates \
    libssl3 \
    && rm -rf /var/lib/apt/lists/*

# Copy binary from builder
COPY --from=builder /app/target/release/german-telegram-bot /app/bot

# Run the bot
CMD ["/app/bot"]
