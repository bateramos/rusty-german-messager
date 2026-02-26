use anyhow::Result;
use serde::{Deserialize, Serialize};
use teloxide::utils::command::BotCommands;

use std::fs;
use std::path::Path;
use std::collections::HashMap;

/// Ollama API request pub structure
#[derive(Debug, Serialize)]
pub struct OllamaRequest {
    pub model: String,
    pub prompt: String,
    pub stream: bool,
}

/// Ollama API response pub structure
#[derive(Debug, Deserialize)]
pub struct OllamaResponse {
    pub response: String,
}

/// Hidden bot commands (not advertised to users)
#[derive(BotCommands, Clone)]
#[command(rename_rule = "lowercase")]
pub enum Command {
    #[command(description = "hidden")]
    Clear,
    #[command(description = "hidden")]
    Tips,
    Learn,
}

/// Conversation message
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ConversationMessage {
    pub role: String,      // "user" or "assistant"
    pub content: String,
    timestamp: i64,
}

/// Conversation summary
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ConversationSummary {
    message_count: usize,
    content: String,  // Summary from Ollama including grammar feedback
    timestamp: i64,
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq)]
pub enum Lang {
    ENG,
    PT,
    DEU
}

impl Lang {
    pub fn from_code(code: &str) -> Option<Self> {
        match code.to_lowercase().as_str() {
            "en" | "eng" => Some(Lang::ENG),
            "pt" | "por" => Some(Lang::PT),
            "de" | "deu" | "ger" => Some(Lang::DEU),
            _ => None,
        }
    }

    pub fn to_code(&self) -> &'static str {
        match self {
            Lang::ENG => "eng",
            Lang::PT => "pt",
            Lang::DEU => "deu",
        }
    }

    pub fn to_display_name(&self) -> &'static str {
        match self {
            Lang::ENG => "English",
            Lang::PT => "Português",
            Lang::DEU => "Deutsch",
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct UserMemory {
    pub current_window: Vec<ConversationMessage>,
    pub summaries: Vec<ConversationSummary>,
    pub max_window_size: usize,
    pub original_lang: Lang,
    pub learning_lang: Lang,
}

impl UserMemory {
    pub fn new(max_window_size: usize) -> Self {
        Self {
            current_window: Vec::new(),
            summaries: Vec::new(),
            max_window_size,
            original_lang: Lang::ENG,
            learning_lang: Lang::DEU,
        }
    }

    pub fn new_with_languages(max_window_size: usize, original_lang: Lang, learning_lang: Lang) -> Self {
        Self {
            current_window: Vec::new(),
            summaries: Vec::new(),
            max_window_size,
            original_lang,
            learning_lang,
        }
    }

    pub fn set_learning_lang(&mut self, lang: Lang) {
        self.learning_lang = lang;
    }

    pub fn set_original_lang(&mut self, lang: Lang) {
        self.original_lang = lang;
    }

    pub fn add_message(&mut self, role: &str, content: &str) {
        let msg = ConversationMessage {
            role: role.to_string(),
            content: content.to_string(),
            timestamp: chrono::Utc::now().timestamp(),
        };
        self.current_window.push(msg);
    }

    pub fn needs_summarization(&self) -> bool {
        self.current_window.len() > self.max_window_size
    }

    pub fn get_messages_to_summarize(&self) -> Vec<ConversationMessage> {
        // Get all messages except the last 2
        let keep_count = 2.min(self.current_window.len());
        let summarize_count = self.current_window.len().saturating_sub(keep_count);
        self.current_window[..summarize_count].to_vec()
    }

    pub fn apply_summary(&mut self, summary_text: String) {
        let messages_to_remove = self.current_window.len().saturating_sub(2);

        if messages_to_remove > 0 {
            let summary = ConversationSummary {
                message_count: messages_to_remove,
                content: summary_text,
                timestamp: chrono::Utc::now().timestamp(),
            };

            self.summaries.push(summary);
            self.current_window = self.current_window.split_off(messages_to_remove);
        }
    }

    pub fn build_context(&self) -> String {
        let mut context = String::new();

        // Add summaries
        if !self.summaries.is_empty() {
            context.push_str("=== Vorherige Gespräche (Zusammenfassung) ===\n\n");
            for (idx, summary) in self.summaries.iter().enumerate() {
                context.push_str(&format!("Zusammenfassung {}:\n{}\n\n", idx + 1, summary.content));
            }
        }

        // Add recent messages
        if !self.current_window.is_empty() {
            context.push_str("=== Aktuelle Konversation ===\n\n");
            for msg in &self.current_window {
                let role = if msg.role == "user" { "Benutzer" } else { "Assistent" };
                context.push_str(&format!("{}: {}\n", role, msg.content));
            }
        }

        context
    }

    pub fn clear(&mut self) {
        self.current_window.clear();
        self.summaries.clear();
    }
}

/// Per-user conversation memory
/// Memory store for all users
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MemoryStore {
    pub users: HashMap<i64, UserMemory>,
}

impl MemoryStore {
    pub fn new() -> Self {
        Self {
            users: HashMap::new(),
        }
    }

    pub fn get_or_create_user(&mut self, user_id: i64, max_window_size: usize) -> &mut UserMemory {
        self.users
            .entry(user_id)
            .or_insert_with(|| UserMemory::new(max_window_size))
    }

    pub fn save_to_file<P: AsRef<Path>>(&self, path: P) -> Result<()> {
        let json = serde_json::to_string_pretty(self)?;
        fs::write(path, json)?;
        Ok(())
    }

    pub fn load_from_file<P: AsRef<Path>>(path: P) -> Result<Self> {
        let content = fs::read_to_string(path)?;
        let store = serde_json::from_str(&content)?;
        Ok(store)
    }
}

