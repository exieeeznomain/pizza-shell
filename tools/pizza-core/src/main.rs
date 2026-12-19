use std::env;
use std::fs;
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

fn find_backlight_dir() -> Option<PathBuf> {
    let base = Path::new("/sys/class/backlight");
    let entries = fs::read_dir(base).ok()?;
    for entry in entries.flatten() {
        let p = entry.path();
        if p.join("brightness").exists() && p.join("max_brightness").exists() {
            return Some(p);
        }
    }
    None
}

fn brightness_get() -> i32 {
    if let Some(dir) = find_backlight_dir() {
        let cur: f64 = fs::read_to_string(dir.join("brightness"))
            .ok()
            .and_then(|s| s.trim().parse().ok())
            .unwrap_or(100.0);
        let max: f64 = fs::read_to_string(dir.join("max_brightness"))
            .ok()
            .and_then(|s| s.trim().parse().ok())
            .unwrap_or(100.0);
        if max > 0.0 {
            let pct = ((cur / max) * 100.0).round() as i32;
            println!("{}", pct.clamp(0, 100));
            return 0;
        }
    }
    delegate_legacy(&["brightness".into(), "get".into()])
}

fn brightness_set(pct_str: &str) -> i32 {
    if let (Some(dir), Ok(pct_raw)) = (find_backlight_dir(), pct_str.parse::<f64>()) {
        let pct = pct_raw.clamp(1.0, 100.0);
        let max: f64 = fs::read_to_string(dir.join("max_brightness"))
            .ok()
            .and_then(|s| s.trim().parse().ok())
            .unwrap_or(0.0);
        if max > 0.0 {
            let raw = ((pct / 100.0) * max).round() as u64;
            let name = dir
                .file_name()
                .and_then(|n| n.to_str())
                .unwrap_or("intel_backlight");
            let status = Command::new("gdbus")
                .args([
                    "call",
                    "--system",
                    "--dest",
                    "org.freedesktop.login1",
                    "--object-path",
                    "/org/freedesktop/login1/session/auto",
                    "--method",
                    "org.freedesktop.login1.Session.SetBrightness",
                    "backlight",
                    name,
                    &raw.to_string(),
                ])
                .stdout(Stdio::null())
                .stderr(Stdio::null())
                .status();
            if let Ok(st) = status {
                if st.success() {
                    return 0;
                }
            }
        }
    }
    delegate_legacy(&["brightness".into(), "set".into(), pct_str.into()])
}

fn system_fingerprint() -> i32 {
    if let Ok(out) = Command::new("fprintd-list")
        .arg(env::var("USER").unwrap_or_else(|_| "root".into()))
        .output()
    {
        if out.status.success() {
            let txt = String::from_utf8_lossy(&out.stdout);
            if txt.contains("Finger") || txt.contains("finger") {
                println!("true");
                return 0;
            }
        }
    }
    delegate_legacy(&["system".into(), "fingerprint".into()])
}

fn screentime(args: &[String]) -> i32 {
    // The installed executable is in bin/ next to the bundled libexec/ directory.
    let backend = match env::current_exe() {
        Ok(exe) => exe.with_file_name("../libexec/serpantinum-core"),
        Err(err) => {
            eprintln!("pizza-core screentime: {err}");
            return 1;
        }
    };
    // Preserve the command name used by pizza-shelld to stop the tracker.
    let err = Command::new(backend).arg0("pizza-core").args(args).exec();
    eprintln!("pizza-core screentime: {err}");
    1
}

fn delegate_legacy(args: &[String]) -> i32 {
    if let Ok(path_env) = env::var("PATH") {
        for dir in path_env.split(':') {
            let cand = Path::new(dir).join("qs-core");
            if cand.exists() {
                let _ = Command::new(cand).args(args).exec();
            }
        }
    }
    let _ = Command::new("notify-send").args(args);
    0
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    if args.is_empty() {
        println!("pizza-core 0.1.0");
        return;
    }
    let code = match args.first().map(|s| s.as_str()) {
        Some("screentime") => screentime(&args),
        Some("brightness") => match args.get(1).map(|s| s.as_str()) {
            Some("get") => brightness_get(),
            Some("set") => {
                let val = args.get(2).map(|s| s.as_str()).unwrap_or("100");
                brightness_set(val)
            }
            _ => delegate_legacy(&args),
        },
        Some("system") if args.get(1).map(|s| s.as_str()) == Some("fingerprint") => {
            system_fingerprint()
        }
        _ => delegate_legacy(&args),
    };
    std::process::exit(code);
}
