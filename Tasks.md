This is a new project. The core use case is to have a Telegram companion for learning german.
The user can:
- Chat in german with the bot, about all sort of topics in Telegram.
- At the end of the week (Friday night) the bot will check all the chats and post to the same Telegram chat the mistakes made regularly and tips on how to improve.

The technical components should be:
- **Docker Compose orchestration** running on Arduino UNO Q (4GB RAM)
- **Container 1**: Ollama with Llama 3.2 (German LLM)
- **Container 2**: ZeroClaw (Telegram bot framework)
- **Storage**: Local encrypted SQLite database (in a volume)
- **Networking**: Docker internal network for service communication

Architecture benefits:
- Dev/prod environment parity (same docker-compose.yml)
- Easy deployment and updates
- Resource isolation and management
- Simple service discovery (ollama:11434)
- Persistent data with volumes

The project should be executed in phases.

0 - Set up Docker Compose infrastructure (Ollama + ZeroClaw containers)
1 - A Telegram chat that replies anything when a new message is posted
2 - The messages are now in german (integrated with Ollama)
3 - The user have conversation with the bot (the bot remembers some things)
4 - The messages from the user are stored (SQLite volume)
5 - The final report at the end of the week is posted to the chat

## Why Telegram instead of WhatsApp?
- **No business account needed** - Just create a bot with @BotFather
- **Free API** - No costs or complex verification
- **Easier setup** - Get token in 2 minutes
- **Better Rust support** - Excellent libraries like teloxide
- **Simpler integration** - Works great with zeroclaw
