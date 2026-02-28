use crate::entity::Lang;

// Include generated translations (built at compile time from YAML)
include!(concat!(env!("OUT_DIR"), "/translations.rs"));

/// Language translations (fully compiled at build time)
pub struct Translations;

impl Translations {
    pub fn new() -> Self {
        Self
    }

    pub fn get(&self, lang: Lang, key: &str) -> String {
        let value = match lang {
            Lang::DEU => LANG_DEU.get(key),
            Lang::ENG => LANG_ENG.get(key),
            Lang::PT => LANG_PT.get(key),
        };

        value
            .map(|s| s.to_string())
            .unwrap_or_else(|| format!("[MISSING: {}]", key))
    }

    pub fn get_with_params(&self, lang: Lang, key: &str, params: &[&str]) -> String {
        let mut text = self.get(lang, key);

        for value in params {
            text = text.replacen("{}", value, 1);
        }

        text
    }
}
