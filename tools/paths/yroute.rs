//! Records each call of a feature's operation and how it ended, for checking the route an acceptance test says it
//! takes (behaviour in the language § 12). Each record is a line `test<TAB>operation<TAB>ending`, appended to the
//! file `$YROUTE_OUT`; the test is the name of the thread it runs on, as `cargo test` names it.

use std::io::Write;
use std::sync::Mutex;

static OUT: Mutex<()> = Mutex::new(());

/// Records that an operation ended so.
pub fn record(operation: &str, ending: &str) {
    let Ok(path) = std::env::var("YROUTE_OUT") else { return };
    let test = std::thread::current().name().unwrap_or("").to_string();
    let _held = OUT.lock().unwrap_or_else(|e| e.into_inner());
    let mut f = std::fs::OpenOptions::new().create(true).append(true).open(path).expect("YROUTE_OUT");
    writeln!(f, "{test}\t{operation}\t{ending}").expect("YROUTE_OUT");
}

/// What an operation gave, to say how it ended.
pub struct Probe<'a, T>(pub &'a T);

/// How an operation that can fail ended: `ok`, or its failure's case, `window_closed`.
pub trait ViaResult {
    fn ending(&self) -> String;
}

impl<T, E: std::fmt::Debug> ViaResult for Probe<'_, Result<T, E>> {
    fn ending(&self) -> String {
        match self.0 {
            Ok(_) => "ok".to_string(),
            Err(e) => snake(&format!("{e:?}")),
        }
    }
}

/// How an operation that cannot fail ended: always `ok`.
pub trait ViaAny {
    fn ending(&self) -> String;
}

impl<T> ViaAny for &Probe<'_, T> {
    fn ending(&self) -> String {
        "ok".to_string()
    }
}

/// A case's name from its value's debug form: `Unreadable { failure: .. }` is `unreadable`.
fn snake(debug: &str) -> String {
    let name: String = debug.chars().take_while(|c| c.is_alphanumeric() || *c == '_').collect();
    let mut out = String::new();
    for (i, c) in name.chars().enumerate() {
        if c.is_uppercase() {
            if i > 0 {
                out.push('_');
            }
            out.extend(c.to_lowercase());
        } else {
            out.push(c);
        }
    }
    out
}
