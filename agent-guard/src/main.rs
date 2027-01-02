//! agent-guard pi < {"tool": "...", "input": {...}, "cwd": "..."}
//! prints {"decision": "allow"|"ask"|"deny", "reason": "..."}.
//! Any input error prints a deny: the caller must fail closed anyway.

use agent_guard::{decide, Decision, Env};
use serde_json::{json, Value};
use std::io::{Read, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

fn real_env() -> Env {
    let home = PathBuf::from(std::env::var_os("HOME").unwrap_or_default());
    let deny_file = std::env::var_os("DOTFILES_PUBLIC_DENY")
        .map(PathBuf::from)
        .unwrap_or_else(|| home.join("dotfiles-work/work/public-deny.txt"));
    Env {
        in_venv: std::env::var_os("VIRTUAL_ENV").is_some() || std::env::var_os("CONDA_PREFIX").is_some(),
        home,
        // Same test as .githooks/pre-commit: origin is github.com[:/]TristanBietsch/dotfiles(.git)?
        is_public_repo: Box::new(|path: &Path| {
            let Some(dir) = path.ancestors().find(|a| a.is_dir()) else { return false };
            let out = Command::new("git").arg("-C").arg(dir).args(["remote", "get-url", "origin"]).output();
            let url = out.map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string()).unwrap_or_default();
            let url = url.strip_suffix(".git").unwrap_or(&url);
            url.ends_with("github.com:TristanBietsch/dotfiles") || url.ends_with("github.com/TristanBietsch/dotfiles")
        }),
        // Same semantics as pre-commit: grep -i -E -f <deny list minus comments>.
        // No file means no list (as in pre-commit); a grep failure counts as a match.
        deny_listed: Box::new(move |text: &str| {
            let Ok(list) = std::fs::read_to_string(&deny_file) else { return false };
            let terms: Vec<&str> = list.lines().filter(|l| !l.is_empty() && !l.starts_with('#')).collect();
            if terms.is_empty() {
                return false;
            }
            let mut cmd = Command::new("grep");
            cmd.args(["-q", "-i", "-E"]);
            for t in &terms {
                cmd.arg("-e").arg(t);
            }
            let Ok(mut child) = cmd.stdin(Stdio::piped()).stdout(Stdio::null()).stderr(Stdio::null()).spawn() else {
                return true;
            };
            let _ = child.stdin.take().map(|mut i| i.write_all(text.as_bytes()));
            !matches!(child.wait().map(|s| s.code()), Ok(Some(1)))
        }),
        git_alias: Box::new(|dir: &Path, name: &str| {
            let o = Command::new("git").arg("-C").arg(dir).args(["config", "--get", &format!("alias.{name}")]).output().ok()?;
            o.status.success().then(|| String::from_utf8_lossy(&o.stdout).trim().to_string())
        }),
    }
}

fn run() -> Result<(Decision, String), String> {
    if std::env::args().nth(1).as_deref() != Some("pi") {
        return Err("usage: agent-guard pi < {tool, input, cwd}".into());
    }
    let mut buf = String::new();
    std::io::stdin().read_to_string(&mut buf).map_err(|e| format!("reading stdin: {e}"))?;
    let v: Value = serde_json::from_str(&buf).map_err(|e| format!("bad input JSON: {e}"))?;
    let tool = v["tool"].as_str().ok_or("input has no tool")?;
    let cwd = v["cwd"].as_str().ok_or("input has no cwd")?;
    let input = v.get("input").cloned().unwrap_or(Value::Null);
    let verdict = decide(tool, &input, Path::new(cwd), &real_env());
    Ok((verdict.decision, verdict.reason))
}

fn main() {
    let (d, reason) = run().unwrap_or_else(|e| (Decision::Deny, format!("agent-guard: {e}")));
    println!("{}", json!({ "decision": d.as_str(), "reason": reason }));
}
