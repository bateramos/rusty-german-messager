use anyhow::Result;
use log::{error, info, warn};
use std::env;
use std::path::Path;
use std::sync::Arc;
use teloxide::prelude::*;
use tokio::sync::Mutex;

mod entity;
mod lang;

use entity::*;
use lang::Translations;

/// Call Ollama API directly
async fn call_ollama(prompt: &str) -> Result<String> {
    let ollama_url = env::var("OLLAMA_URL").unwrap_or_else(|_| "http://ollama:11434".to_string());
    let model = env::var("OLLAMA_MODEL").unwrap_or_else(|_| "llama3.2:1b".to_string());

    info!("Calling Ollama at {} with model {}", ollama_url, model);
    info!("Prompt: {}", prompt);

    let client = reqwest::Client::new();
    let request = OllamaRequest {
        model,
        prompt: prompt.to_string(),
        stream: false,
    };

    let response = client
        .post(format!("{}/api/generate", ollama_url))
        .json(&request)
        .send()
        .await?;

    if !response.status().is_success() {
        let status = response.status();
        let body = response.text().await?;
        error!("Ollama API error: {} - {}", status, body);
        anyhow::bail!("Ollama API returned error: {}", status);
    }

    let ollama_response: OllamaResponse = response.json().await?;
    info!("Ollama response: {}", ollama_response.response);

    Ok(ollama_response.response)
}

/// Generate a summary of conversation messages using Ollama
async fn generate_summary(messages: &[ConversationMessage], translations: &Arc<Translations>, ui_lang: &Lang) -> Result<String> {
    let mut conversation_text = String::new();

    for msg in messages {
        let role = if msg.role == "user" { "Benutzer" } else { "Assistent" };
        conversation_text.push_str(&format!("{}: {}\n", role, msg.content));
    }

    let prompt = translations.get_with_params(*ui_lang, "summary", &[&conversation_text]);

    info!("Generating summary for {} messages", messages.len());
    call_ollama(&prompt).await
}

/// Save memory store to disk
async fn save_memory(store: &MemoryStore, path: &str) {
    match store.save_to_file(path) {
        Ok(_) => info!("Memory saved to {}", path),
        Err(e) => error!("Failed to save memory: {}", e),
    }
}

/// Generate grammar tips from conversation history
async fn generate_grammar_tips(messages: &[ConversationMessage], translations: &Arc<Translations>, ui_lang: &Lang) -> Result<String> {
    if messages.is_empty() {
        // No conversation history - provide general C1 tips
        let prompt = translations.get(*ui_lang, "generate_grammar_tips_no_message");
        return call_ollama(&prompt).await;
    }

    // Has conversation history - analyze for mistakes
    let mut conversation_text = String::new();
    for msg in messages {
        if msg.role == "user" {
            conversation_text.push_str(&format!("{}\n", msg.content));
        }
    }
    let prompt = translations.get_with_params(*ui_lang, "generate_grammar_tips", &[&conversation_text]);

    call_ollama(&prompt).await
}

/// Handle hidden commands (like /clear for debugging)
async fn handle_command(
    bot: Bot,
    msg: Message,
    cmd: Command,
    memory_store: Arc<Mutex<MemoryStore>>,
    memory_path: Arc<String>,
    translations: Arc<Translations>,
) -> ResponseResult<()> {
    let user_id = msg.chat.id.0;
    let mut store = memory_store.lock().await;
    let ui_lang = store.users.get(&user_id).map(|u| u.learning_lang).unwrap_or(Lang::DEU);

    match cmd {
        Command::Clear => {
            if let Some(user_memory) = store.users.get_mut(&user_id) {
                user_memory.clear();
                save_memory(&store, &memory_path).await;
                let msg_text = translations.get(ui_lang, "erase_message_success");
                bot.send_message(msg.chat.id, msg_text).await?;
            } else {
                let msg_text = translations.get(ui_lang, "erase_message_no_message_error");
                bot.send_message(msg.chat.id, msg_text).await?;
            }
        }
        Command::Tips => {
            // Send typing indicator
            bot.send_chat_action(msg.chat.id, teloxide::types::ChatAction::Typing)
                .await?;

            let store = memory_store.lock().await;

            // Get all messages from current window and summaries
            let mut all_messages = Vec::new();

            if let Some(user_memory) = store.users.get(&user_id) {
                all_messages = user_memory.current_window.clone();
            }

            // Drop lock before calling Ollama
            drop(store);

            info!("Generating grammar tips for user {} ({} messages)", user_id, all_messages.len());

            match generate_grammar_tips(&all_messages, &translations, &ui_lang).await {
                Ok(tips) => {
                    bot.send_message(msg.chat.id, tips).await?;
                }
                Err(e) => {
                    error!("Error generating grammar tips: {}", e);
                    let store = memory_store.lock().await;
                    let ui_lang = store.users.get(&user_id).map(|u| u.learning_lang).unwrap_or(Lang::DEU);
                    let error_msg = translations.get(ui_lang, "generate_grammar_tips_error");
                    bot.send_message(msg.chat.id, error_msg).await?;
                }
            }
        },
        Command::Learn => {
            // Parse language from message text
            let text = msg.text().unwrap_or("");
            let parts: Vec<&str> = text.split_whitespace().collect();

            if parts.len() < 2 {
                bot.send_message(msg.chat.id, "Usage: /learn <language>\nExample: /learn de")
                    .await?;
                return Ok(());
            }

            let lang_code = parts[1];
            if let Some(new_lang) = Lang::from_code(lang_code) {
                let mut store = memory_store.lock().await;
                let max_window_size = env::var("MAX_WINDOW_SIZE")
                    .unwrap_or_else(|_| "10".to_string())
                    .parse::<usize>()
                    .unwrap_or(10);

                let user_memory = store.get_or_create_user(user_id, max_window_size);
                user_memory.set_learning_lang(new_lang);

                save_memory(&store, &memory_path).await;

                let msg_text = format!("✓ Learning language changed to {}.", new_lang.to_display_name());
                bot.send_message(msg.chat.id, msg_text).await?;
            } else {
                bot.send_message(msg.chat.id, "Invalid language. Available: de, en, pt")
                    .await?;
            }
        }
    }
    drop(store);

    Ok(())
}

/// Handle regular messages
async fn handle_message(
    bot: Bot,
    msg: Message,
    memory_store: Arc<Mutex<MemoryStore>>,
    memory_path: Arc<String>,
    translations: Arc<Translations>,
) -> ResponseResult<()> {
    let text = match msg.text() {
        Some(text) => text,
        None => {
            let user_id = msg.chat.id.0;
            let store = memory_store.lock().await;
            let ui_lang = store.users.get(&user_id).map(|u| u.learning_lang).unwrap_or(Lang::DEU);
            let error_msg = translations.get(ui_lang, "no_message_error");
            bot.send_message(msg.chat.id, error_msg).await?;
            return Ok(());
        }
    };

    let user_id = msg.chat.id.0;
    let store = memory_store.lock().await;
    let ui_lang = store.users.get(&user_id).map(|u| u.learning_lang).unwrap_or(Lang::DEU);
    drop(store);

    info!("Received message from user {}: {}", user_id, text);

    // Send "typing" action
    bot.send_chat_action(msg.chat.id, teloxide::types::ChatAction::Typing)
        .await?;

    // Get or create user memory
    let max_window_size = env::var("MAX_WINDOW_SIZE")
        .unwrap_or_else(|_| "10".to_string())
        .parse::<usize>()
        .unwrap_or(10);

    let mut store = memory_store.lock().await;
    let user_memory = store.get_or_create_user(user_id, max_window_size);

    // Check if we need to summarize before adding new message
    if user_memory.needs_summarization() {
        info!("Window full for user {}, generating summary...", user_id);

        let messages_to_summarize = user_memory.get_messages_to_summarize();

        // Drop the lock while we call Ollama
        drop(store);

        match generate_summary(&messages_to_summarize, &translations, &ui_lang).await {
            Ok(summary) => {
                info!("Summary generated: {}", summary);

                // Re-acquire lock and apply summary
                let mut store = memory_store.lock().await;
                let user_memory = store.get_or_create_user(user_id, max_window_size);
                user_memory.apply_summary(summary);

                // Save to disk
                save_memory(&store, &memory_path).await;

                info!("Summary applied and saved for user {}", user_id);
            }
            Err(e) => {
                warn!("Failed to generate summary: {}", e);
            }
        }
        // Re-acquire lock for further processing
        store = memory_store.lock().await;
    }

    // Add user message to window
    let user_memory = store.get_or_create_user(user_id, max_window_size);
    user_memory.add_message("user", text);

    // Build context for Ollama
    // Note: System prompt is already in the Ollama Modelfile
    let context = user_memory.build_context();
    let prompt = format!(
        "{}\n\n=== Neue Nachricht ===\nUser: {}\n\nAssistent:",
        context, text
    );

    // Drop the lock while we call Ollama
    drop(store);

    // Call Ollama with context
    match call_ollama(&prompt).await {
        Ok(response) => {
            info!("Sending response to user {}: {}", user_id, response);

            // Add assistant response to memory
            let mut store = memory_store.lock().await;
            let user_memory = store.get_or_create_user(user_id, max_window_size);
            user_memory.add_message("assistant", &response);

            // Save to disk
            save_memory(&store, &memory_path).await;

            bot.send_message(msg.chat.id, response).await?;
        }
        Err(e) => {
            error!("Error calling Ollama: {}", e);
            let store = memory_store.lock().await;
            let ui_lang = store.users.get(&user_id).map(|u| u.learning_lang).unwrap_or(Lang::DEU);
            let error_msg = translations.get(ui_lang, "error_message");
            bot.send_message(msg.chat.id, error_msg).await?;
        }
    }

    Ok(())
}

#[tokio::main]
async fn main() -> Result<()> {
    // Initialize logging
    env_logger::init();

    info!("Starting German Telegram Bot with Conversation Memory...");

    // Get bot token from environment
    let bot_token = env::var("TELEGRAM_BOT_TOKEN")
        .expect("TELEGRAM_BOT_TOKEN must be set");

    let bot = Bot::new(bot_token);

    // Memory file path
    let memory_path = env::var("MEMORY_PATH")
        .unwrap_or_else(|_| "/data/conversation_memory.json".to_string());

    info!("Memory path: {}", memory_path);

    let max_window_size = env::var("MAX_WINDOW_SIZE")
        .unwrap_or_else(|_| "10".to_string())
        .parse::<usize>()
        .unwrap_or(10);
    info!("Max Window Size: {}", max_window_size);

    // Load or create memory store
    let memory_store = if Path::new(&memory_path).exists() {
        match MemoryStore::load_from_file(&memory_path) {
            Ok(store) => {
                info!("Loaded existing memory with {} users", store.users.len());
                store
            }
            Err(e) => {
                warn!("Failed to load memory file: {}. Starting fresh.", e);
                MemoryStore::new()
            }
        }
    } else {
        info!("No existing memory file. Starting fresh.");
        MemoryStore::new()
    };

    let memory_store = Arc::new(Mutex::new(memory_store));
    let memory_path = Arc::new(memory_path);

    // Load translations (compiled at build time)
    let translations = Arc::new(Translations::new());
    info!("Translations loaded");

    info!("Bot initialized successfully");

    // Create dispatcher with memory
    let handler = Update::filter_message()
        .branch(
            // Branch 1: Handle commands (like /clear)
            dptree::entry()
                .filter_command::<Command>()
                .endpoint({
                    let memory_store = memory_store.clone();
                    let memory_path = memory_path.clone();
                    let translations = translations.clone();
                    move |bot, msg, cmd| {
                        let memory_store = memory_store.clone();
                        let memory_path = memory_path.clone();
                        let translations = translations.clone();
                        async move { handle_command(bot, msg, cmd, memory_store, memory_path, translations).await }
                    }
                }),
        )
        .branch(
            // Branch 2: Handle regular messages
            dptree::endpoint({
                let memory_store = memory_store.clone();
                let memory_path = memory_path.clone();
                let translations = translations.clone();
                move |bot, msg| {
                    let memory_store = memory_store.clone();
                    let memory_path = memory_path.clone();
                    let translations = translations.clone();
                    async move { handle_message(bot, msg, memory_store, memory_path, translations).await }
                }
            }),
        );

    // Start the bot
    info!("Starting message handler...");
    Dispatcher::builder(bot, handler)
        .enable_ctrlc_handler()
        .build()
        .dispatch()
        .await;

    Ok(())
}
