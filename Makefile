.PHONY: help start stop restart logs build pull clean status shell-bot shell-ollama test deploy fix-space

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
	@echo "  build           - Build rusty-bot container"
	@echo "  pull            - Pull latest images"
	@echo "  clean           - Stop and remove containers/volumes"
	@echo "  status          - Show service status"
	@echo "  shell-bot       - Open shell in rusty-bot container"
	@echo "  shell-ollama    - Open shell in Ollama container"
	@echo "  test            - Test bot connection"
	@echo "  pull-model      - Download Llama 3.2 model"
	@echo "  build-model     - Build custom model from Modelfile"
	@echo ""
	@echo "Deployment:"
	@echo "  deploy          - Deploy to Arduino (set ARDUINO_HOST first)"
	@echo "                    Example: make deploy ARDUINO_HOST=user@192.168.1.100"
	@echo "                    With model replacement: make deploy REPLACE_MODEL=true ARDUINO_HOST=user@ip"
	@echo ""
	@echo "Troubleshooting:"
	@echo "  fix-space       - Fix Docker 'no space left' issues"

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

# Shell into rusty-bot
shell-bot:
	docker compose exec rusty-bot sh

# Shell into Ollama
shell-ollama:
	docker compose exec ollama bash

# Test bot
test:
	@echo "Testing Ollama connection..."
	@docker compose exec ollama curl -s http://localhost:11434/api/tags | head -n 5
	@echo ""
	@echo "Checking rusty-bot logs..."
	@docker compose logs --tail 20 rusty-bot

# Pull Llama model
pull-model:
	@echo "Downloading Llama 3.2:1b model (this may take 3-10 minutes)..."
	docker compose exec ollama ollama pull llama3.2:1b
	@echo "Model downloaded! Verifying..."
	docker compose exec ollama ollama list

# Build custom model from Modelfile
build-model:
	@./scripts/build-model.sh

# Deploy to Arduino
deploy:
	@if [ "$(REPLACE_MODEL)" = "true" ]; then \
		./scripts/deploy.sh --replace-model $(ARDUINO_HOST); \
	else \
		./scripts/deploy.sh $(ARDUINO_HOST); \
	fi

# Fix Docker space issues
fix-space:
	@echo "Docker Space Diagnostics"
	@echo "========================"
	@echo ""
	@docker system df
	@echo ""
	@echo "Disk Space:"
	@df -h /var/lib/docker 2>/dev/null || df -h
	@echo ""
	@read -p "Clean up Docker (removes unused images/containers)? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		docker system prune -a; \
		echo ""; \
		echo "Cleanup complete! New usage:"; \
		docker system df; \
	fi
