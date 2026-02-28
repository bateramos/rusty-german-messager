use std::env;
use std::fs;
use std::path::Path;
use serde_yaml::Value;

fn main() {
    let out_dir = env::var("OUT_DIR").unwrap();
    let dest_path = Path::new(&out_dir).join("translations.rs");

    let mut rust_code = String::from(
        "// Auto-generated from YAML at build time\n\
         use std::collections::HashMap;\n\
         use once_cell::sync::Lazy;\n\n"
    );

    for lang in &["deu", "eng", "pt"] {
        let path = format!("res/lang/{}.yaml", lang);

        let yaml_content = fs::read_to_string(path)
            .expect("Failed to read deu.yaml");

        let yaml: Value = serde_yaml::from_str(&yaml_content)
            .expect("Failed to parse YAML");

        let static_lazy_map_name = format!("LANG_{}", lang.to_uppercase());
        rust_code.push_str(&format!("pub static {}: Lazy<HashMap<&'static str, &'static str>> = Lazy::new(|| {{\n", static_lazy_map_name)[..]);
        rust_code.push_str("    let mut m = HashMap::new();\n");
        if let Value::Mapping(map) = yaml {
            for (key, value) in map {
                if let (Value::String(k), Value::String(v)) = (key, value) {
                    // Escape special characters in the string
                    let escaped_value = v
                        .replace('\\', "\\\\")
                        .replace('"', "\\\"")
                        .replace('\n', "\\n");
                    rust_code.push_str(&format!("    m.insert(\"{}\", \"{}\");\n", k, escaped_value));
                }
            }
        }

        rust_code.push_str("    m\n");
        rust_code.push_str("});\n");
    }


    // Write generated code
    fs::write(&dest_path, rust_code)
        .expect("Failed to write generated code");

    // Tell Cargo to rerun if YAML changes
    println!("cargo:rerun-if-changed=res/lang/deu.yaml");
}
