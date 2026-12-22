//! Bounded execution for Aurora's player-authored telecomms scripts.
use byondapi::prelude::ByondValue;
use rhai::packages::{ArithmeticPackage, BasicIteratorPackage, LogicPackage, Package};
use rhai::{Dynamic, Engine, ImmutableString, Map, Scope, AST, INT};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::{
    cell::RefCell,
    collections::{BTreeMap, VecDeque},
};

const MAX_SOURCE: usize = 8192;
const MAX_TEXT: usize = 4096;
const MAX_MEMORY_BYTES: usize = 8192;

#[derive(Clone, Deserialize, Serialize)]
struct Signal {
    content: String,
    freq: f64,
    source: String,
    job: String,
    language: String,
    pass: i32,
}

#[derive(Deserialize)]
struct Request {
    signal: Signal,
    #[serde(default)]
    channels: BTreeMap<String, INT>,
    #[serde(default)]
    languages: BTreeMap<String, String>,
    #[serde(default)]
    memory: String,
}

#[derive(Default)]
struct Effects {
    memory: BTreeMap<String, Value>,
    broadcasts: Vec<Signal>,
}

thread_local! {
    static ENGINE: Engine = engine();
    static PROGRAMS: RefCell<VecDeque<(String, AST)>> = const { RefCell::new(VecDeque::new()) };
    static EFFECTS: RefCell<Effects> = RefCell::new(Effects::default());
}

fn engine() -> Engine {
    // Start empty: the standard and core packages both include blocking and
    // expression-evaluating helpers. Keep the allowed packages and functions explicit.
    let mut engine = Engine::new_raw();
    ArithmeticPackage::new().register_into_engine(&mut engine);
    LogicPackage::new().register_into_engine(&mut engine);
    BasicIteratorPackage::new().register_into_engine(&mut engine);
    engine
        .set_optimization_level(rhai::OptimizationLevel::None)
        .set_max_operations(4_000)
        .set_max_variables(128)
        .set_max_functions(32)
        .set_max_call_levels(12)
        .set_max_expr_depths(32, 24)
        .set_max_string_size(MAX_TEXT)
        .set_max_array_size(128)
        .set_max_map_size(64)
        .disable_symbol("import")
        .disable_symbol("export")
        .disable_symbol("eval")
        .disable_symbol("sleep")
        .disable_symbol("parse_json");

    engine.register_fn("to_string", |value: INT| value.to_string());
    engine.register_fn("to_string", |value: f64| value.to_string());
    engine.register_fn("to_string", |value: bool| value.to_string());
    engine.register_fn("len", |text: &str| text.chars().count() as INT);
    engine.register_fn("to_lower", |text: &str| text.to_lowercase());
    engine.register_fn("to_upper", |text: &str| text.to_uppercase());
    engine.register_fn("trim", |text: &str| text.trim().to_owned());
    engine.register_fn("contains", |text: &str, part: &str| text.contains(part));
    engine.register_fn("starts_with", |text: &str, part: &str| {
        text.starts_with(part)
    });
    engine.register_fn("ends_with", |text: &str, part: &str| text.ends_with(part));

    engine.register_fn("memory_get", memory_get);
    engine.register_fn("memory_set", memory_set);
    engine.register_fn("broadcast", broadcast_signal);
    engine
}

fn memory_get(key: ImmutableString) -> Dynamic {
    EFFECTS.with_borrow(|effects| {
        effects
            .memory
            .get(key.as_str())
            .and_then(|value| rhai::serde::to_dynamic(value).ok())
            .unwrap_or(Dynamic::UNIT)
    })
}

fn memory_set(key: ImmutableString, value: Dynamic) -> Result<(), Box<rhai::EvalAltResult>> {
    let value: Value = rhai::serde::from_dynamic(&value).map_err(|_| "Unsupported memory value")?;
    EFFECTS.with_borrow_mut(|effects| {
        if key.len() > 64
            || (!effects.memory.contains_key(key.as_str()) && effects.memory.len() >= 64)
        {
            return Err("Telecomms memory is full".into());
        }
        if value.is_null() {
            effects.memory.remove(key.as_str());
            return Ok(());
        }
        let old_value = effects.memory.insert(key.to_string(), value);
        if serde_json::to_vec(&effects.memory)
            .map_err(|_| "Unsupported memory value")?
            .len()
            > MAX_MEMORY_BYTES
        {
            if let Some(old_value) = old_value {
                effects.memory.insert(key.to_string(), old_value);
            } else {
                effects.memory.remove(key.as_str());
            }
            return Err("Telecomms memory is full".into());
        }
        Ok(())
    })
}

fn broadcast_signal(fields: Map) -> Result<(), Box<rhai::EvalAltResult>> {
    if fields.keys().any(|key| {
        !matches!(
            key.as_str(),
            "content" | "frequency" | "source" | "job" | "language"
        )
    }) {
        return Err("Unknown broadcast field".into());
    }
    let text = |field: &str, default: &str| -> Result<ImmutableString, Box<rhai::EvalAltResult>> {
        match fields.get(field) {
            Some(value) => value
                .clone()
                .into_immutable_string()
                .map_err(|_| format!("Broadcast {field} must be text").into()),
            None => Ok(default.into()),
        }
    };
    if !fields.contains_key("content") {
        return Err("Broadcast content is required".into());
    }
    queue_broadcast(
        text("content", "")?,
        fields.get("frequency").cloned().unwrap_or(Dynamic::UNIT),
        text("source", "")?,
        text("job", "Device")?,
        text("language", "")?,
    )
}

fn queue_broadcast(
    content: ImmutableString,
    freq: Dynamic,
    source: ImmutableString,
    job: ImmutableString,
    language: ImmutableString,
) -> Result<(), Box<rhai::EvalAltResult>> {
    let freq = if freq.is_unit() {
        0.0
    } else {
        number(&freq)
            .filter(|value| *value > 0.0)
            .ok_or("Expected a positive frequency")?
    };
    EFFECTS.with_borrow_mut(|effects| {
        if effects.broadcasts.len() >= 4 {
            return Err("Script exceeded the broadcast limit".into());
        }
        effects.broadcasts.push(Signal {
            content: content.to_string(),
            freq,
            source: source.to_string(),
            job: job.to_string(),
            language: language.to_string(),
            pass: 1,
        });
        Ok(())
    })
}

fn number(value: &Dynamic) -> Option<f64> {
    let value = value
        .as_int()
        .map(|value| value as f64)
        .or_else(|_| value.as_float())
        .ok()?;
    value.is_finite().then_some(value)
}

fn compile(engine: &Engine, source: &str) -> Result<AST, String> {
    if source.len() > MAX_SOURCE {
        return Err("Script exceeds the source size limit".into());
    }
    PROGRAMS.with_borrow_mut(|programs| {
        if let Some(entry) = programs
            .iter()
            .position(|(cached, _)| cached == source)
            .and_then(|index| programs.remove(index))
        {
            let ast = entry.1.clone();
            programs.push_back(entry);
            return Ok(ast);
        }
        let ast = engine.compile(source).map_err(|error| error.to_string())?;
        if programs.len() == 32 {
            programs.pop_front();
        }
        programs.push_back((source.to_owned(), ast.clone()));
        Ok(ast)
    })
}

fn read_signal(scope: &Scope<'_>) -> Result<Signal, String> {
    let fields = scope
        .get_value::<Map>("signal")
        .ok_or("signal must be a map")?;
    let text = |name: &str| {
        fields
            .get(name)
            .and_then(|value| value.clone().into_immutable_string().ok())
            .map(Into::into)
            .ok_or_else(|| format!("Signal {name} must be text"))
    };
    let freq = fields
        .get("frequency")
        .and_then(number)
        .ok_or("Signal frequency must be numeric")?;
    let pass = fields
        .get("pass")
        .and_then(|value| value.as_bool().ok())
        .ok_or("Signal pass must be a boolean")?;
    Ok(Signal {
        content: text("content")?,
        freq,
        source: text("source")?,
        job: text("job")?,
        language: text("language")?,
        pass: i32::from(pass),
    })
}

fn run(engine: &Engine, source: &str, request: Request) -> Result<Value, String> {
    let ast = compile(engine, source)?;
    let mut scope = Scope::new();
    let signal = request.signal;
    scope.push(
        "signal",
        Map::from_iter([
            ("content".into(), Dynamic::from(signal.content)),
            ("frequency".into(), Dynamic::from_int(signal.freq as INT)),
            ("source".into(), Dynamic::from(signal.source)),
            ("job".into(), Dynamic::from(signal.job)),
            ("language".into(), Dynamic::from(signal.language)),
            ("pass".into(), Dynamic::from_bool(signal.pass != 0)),
        ]),
    );
    scope.push_constant(
        "channels",
        request
            .channels
            .into_iter()
            .map(|(name, value)| (name.into(), Dynamic::from_int(value)))
            .collect::<Map>(),
    );
    scope.push_constant(
        "languages",
        request
            .languages
            .into_iter()
            .map(|(name, value)| (name.into(), Dynamic::from(value)))
            .collect::<Map>(),
    );
    scope.push_constant("PI", std::f64::consts::PI);
    scope.push_constant("E", std::f64::consts::E);

    let memory = if request.memory.is_empty() {
        BTreeMap::new()
    } else if request.memory.len() <= MAX_MEMORY_BYTES {
        serde_json::from_str(&request.memory).map_err(|error| error.to_string())?
    } else {
        return Err("Telecomms memory is full".into());
    };
    EFFECTS.with_borrow_mut(|effects| {
        *effects = Effects {
            memory,
            ..Effects::default()
        }
    });
    let result = engine.run_ast_with_scope(&mut scope, &ast);
    let effects = EFFECTS.with_borrow_mut(std::mem::take);
    result.map_err(|error| error.to_string())?;

    let signal = read_signal(&scope)?;
    let memory = serde_json::to_string(&effects.memory).map_err(|error| error.to_string())?;
    Ok(json!({ "ok": true, "signal": signal, "memory": memory, "broadcasts": effects.broadcasts }))
}

fn response(result: Result<Value, String>) -> ByondValue {
    let json = result
        .unwrap_or_else(|error| json!({ "ok": false, "error": error }))
        .to_string();
    ByondValue::new_str(json).unwrap_or_else(|_| ByondValue::null())
}

fn argument(args: &[ByondValue], index: usize) -> Result<String, String> {
    args.get(index)
        .ok_or_else(|| "Missing NTSL argument".to_owned())?
        .get_string()
        .map_err(|_| "NTSL arguments must be text".to_owned())
}

/// Compile a player-authored NTSL script.
#[no_mangle]
pub unsafe extern "C" fn ntsl_compile_ffi(
    argc: byondapi::sys::u4c,
    argv: *mut ByondValue,
) -> ByondValue {
    let args = unsafe { byondapi::parse_args(argc, argv) };
    response(argument(&args, 0).and_then(|source| {
        ENGINE.with(|engine| compile(engine, &source).map(|_| json!({ "ok": true })))
    }))
}

/// Run a script against a JSON-encoded signal and return the resulting changes.
#[no_mangle]
pub unsafe extern "C" fn ntsl_run_ffi(
    argc: byondapi::sys::u4c,
    argv: *mut ByondValue,
) -> ByondValue {
    let args = unsafe { byondapi::parse_args(argc, argv) };
    response((|| {
        let source = argument(&args, 0)?;
        let request = argument(&args, 1)?;
        let request = serde_json::from_str(&request).map_err(|error| error.to_string())?;
        ENGINE.with(|engine| run(engine, &source, request))
    })())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn request() -> Request {
        serde_json::from_value(json!({
            "signal": {"content": "radio check", "freq": 1459, "source": "Alice", "job": "Engineer", "language": "Ceti Basic", "pass": 1},
            "channels": {"common": 1459}
        })).unwrap()
    }

    #[test]
    fn memory_and_broadcast_are_returned_only_on_success() {
        ENGINE.with(|engine| {
            let result = run(
                engine,
                r#"memory_set("state", 1); broadcast(#{ content: "test", frequency: signal.frequency });"#,
                request(),
            )
            .unwrap();
            assert_eq!(result["memory"], r#"{"state":1}"#);
            assert_eq!(result["broadcasts"][0]["freq"], 1459.0);

            let mut saved = request();
            saved.memory = result["memory"].as_str().unwrap().to_owned();
            let result = run(
                engine,
                r#"if memory_get("state") == 1 { signal.pass = false; }"#,
                saved,
            )
            .unwrap();
            assert_eq!(result["signal"]["pass"], 0);

            assert!(run(
                engine,
                r#"broadcast(#{ content: "discard" }); while true {}"#,
                request()
            )
            .is_err());
            assert_eq!(
                run(engine, "", request()).unwrap()["broadcasts"],
                json!([])
            );
        });
    }

    #[test]
    fn modern_scripts_receive_named_channels_and_emit_structured_results() {
        ENGINE.with(|engine| {
            let result = run(
                engine,
                r#"
                fn prefix(text) { "[Relay] " + text }
                if signal.frequency == channels.common {
                    signal.content = prefix(signal.content);
                    signal.pass = false;
                    memory_set("last", signal.content);
                    broadcast(#{ content: "normalized", frequency: channels.common });
                }
            "#,
                request(),
            )
            .unwrap();
            assert_eq!(result["signal"]["content"], "[Relay] radio check");
            assert_eq!(result["signal"]["pass"], 0);
            assert_eq!(result["memory"], r#"{"last":"[Relay] radio check"}"#);
            assert_eq!(result["broadcasts"][0]["content"], "normalized");
        });
    }

    #[test]
    fn only_exposes_approved_helpers() {
        ENGINE.with(|engine| {
            for source in [
                "sleep(0);",
                "sleep(0.0);",
                r#"parse_json("{}");"#,
                r#"eval("1");"#,
                r#"import "other" as other;"#,
                "timestamp();",
                "get_fn_metadata_list();",
            ] {
                assert!(run(engine, source, request()).is_err(), "{source}");
            }
        });
    }

    #[test]
    fn reference_counter_and_text_filters_work_without_the_standard_library() {
        ENGINE.with(|engine| {
            let source = r##"
                let count = memory_get("messages");
                if count == () { count = 0; }
                count += 1;
                memory_set("messages", count);
                let message = signal.content.trim().to_upper();
                if message.starts_with("RADIO") && message.contains(" ") && message.ends_with("CHECK") {
                    signal.content = "#" + count.to_string() + " " + message.to_lower();
                }
            "##;
            let result = run(engine, source, request()).unwrap();
            assert_eq!(result["signal"]["content"], "#1 radio check");
            assert_eq!(result["memory"], r#"{"messages":1}"#);
        });
    }

    #[test]
    fn rejects_legacy_syntax_and_entry_points() {
        ENGINE.with(|engine| {
            assert!(compile(engine, r#"$content = "[Relay] " + $content;"#).is_err());
            assert!(run(engine, r#"mem("state", 1);"#, request()).is_err());
            assert!(run(engine, r#"broadcast("message", 1459);"#, request()).is_err());
        });
    }

    #[test]
    fn rejects_invalid_signal_and_broadcast_fields() {
        ENGINE.with(|engine| {
            assert!(run(engine, "signal.pass = 0;", request()).is_err());
            assert!(run(
                engine,
                r#"broadcast(#{ content: "test", freq: 1459 });"#,
                request()
            )
            .is_err());
        });
    }
}
