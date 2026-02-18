.PHONY: help start stop restart logs build pull clean status shell-zeroclaw shell-ollama test

# Default target
help:
	@echo "Rusty German Telegram Bot - Docker Commands"
	@echo ""
	@echo "Usage: make [target]"
	@echo ""
	@echo "Targets:"
	@echo "  start           - Start all services"
	@echo "  stop            - Stop all services"
	@echo "  restart         - Restart all services"
	@echo "  logs            - View logs (follow mode)"
	@echo "  build           - Build ZeroClaw container"
	@echo "  pull            - Pull latest images"
	@echo "  clean           - Stop and remove containers/volumes"
	@echo "  status          - Show service status"
	@echo "  shell-zeroclaw  - Open shell in ZeroClaw container"
	@echo "  shell-ollama    - Open shell in Ollama container"
	@echo "  test            - Test bot connection"
	@echo "  pull-model      - Download Llama 3.2 model"

# Start services
start:
	docker compose up -d
	@echo "Services started! Check logs with: make logs"

# Stop services
stop:
	docker compose down

# Restart services
restart:
	docker compose restart

# View logs
logs:
	docker compose logs -f

# Build containers
build:
	docker compose build

# Pull latest images
pull:
	docker compose pull

# Clean everything
clean:
	@echo "This will remove all containers, networks, and volumes!"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		docker compose down -v; \
		echo "Cleaned!"; \
	fi

# Show status
status:
	docker compose ps
	@echo ""
	@echo "Resource Usage:"
	docker stats --no-stream

# Shell into ZeroClaw
shell-zeroclaw:
	docker compose exec zeroclaw sh

# Shell into Ollama
shell-ollama:
	docker compose exec ollama bash

# Test bot
test:
	@echo "Testing Ollama connection..."
	@docker compose exec ollama curl -s http://localhost:11434/api/tags | head -n 5
	@echo ""
	@echo "Testing ZeroClaw health..."
	@docker compose exec zeroclaw curl -s http://localhost:8080/health || echo "Health check not available"

# Pull Llama model
pull-model:
	@echo "Downloading Llama 3.2:3b model (this may take 5-15 minutes)..."
	docker compose exec ollama ollama pull llama3.2:3b
	@echo "Model downloaded! Verifying..."
	docker compose exec ollama ollama list
