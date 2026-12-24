use raidctl::{json_string, parse, redact, MAX_REPORT_BYTES};
use std::{
    env, fs,
    io::{Read, Write},
    path::{Path, PathBuf},
    time::{SystemTime, UNIX_EPOCH},
};

fn now() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs()
}
fn read_bounded(path: &Path) -> Result<String, String> {
    read_limit(path, MAX_REPORT_BYTES)
}
fn read_limit(path: &Path, limit: u64) -> Result<String, String> {
    let file = fs::File::open(path).map_err(|e| e.to_string())?;
    let mut text = String::new();
    file.take(limit + 1)
        .read_to_string(&mut text)
        .map_err(|e| e.to_string())?;
    if text.len() as u64 > limit {
        return Err("File exceeds allowed size".into());
    }
    Ok(text)
}
fn cache_dir() -> PathBuf {
    env::var_os("RAID_CACHE_DIR")
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("data/cache"))
}
fn load_cache(path: &Path) -> Result<(u64, String), String> {
    let text = read_limit(path, MAX_REPORT_BYTES + 4096)?;
    let (header, report) = text.split_once("\n\n").ok_or("Invalid cache header")?;
    let lines: Vec<_> = header.lines().collect();
    if lines.len() != 3 || lines[0] != "RAID_CACHE_V1" || lines[1] != "source=import" {
        return Err("Unsupported cache format".into());
    }
    let captured = lines[2]
        .strip_prefix("captured_unix=")
        .ok_or("Missing cache timestamp")?
        .parse::<u64>()
        .map_err(|_| "Invalid cache timestamp")?;
    parse(report)?;
    Ok((captured, report.to_owned()))
}
fn import(input: &Path, directory: &Path) -> Result<(), String> {
    let report = redact(&read_bounded(input)?);
    parse(&report)?;
    fs::create_dir_all(directory).map_err(|e| e.to_string())?;
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        fs::set_permissions(directory, fs::Permissions::from_mode(0o700))
            .map_err(|e| e.to_string())?;
    }
    // Unique snapshot files avoid overwriting last known-good data or racing readers.
    let stamp = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_nanos();
    let name = format!("snapshot-{stamp}-{}", std::process::id());
    let path = directory.join(format!("{name}.cache"));
    let temporary = directory.join(format!("{name}.lock.tmp"));
    let mut file = fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(&temporary)
        .map_err(|e| e.to_string())?;
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        file.set_permissions(fs::Permissions::from_mode(0o600))
            .map_err(|e| e.to_string())?;
    }
    file.write_all(
        format!(
            "RAID_CACHE_V1\nsource=import\ncaptured_unix={}\n\n{}",
            now(),
            report
        )
        .as_bytes(),
    )
    .map_err(|e| e.to_string())?;
    file.sync_all().map_err(|e| e.to_string())?;
    drop(file);
    fs::rename(&temporary, &path).map_err(|e| e.to_string())?;
    println!(
        "Imported saved report (not a live measurement): {}",
        path.display()
    );
    Ok(())
}
fn run() -> Result<(), String> {
    let args: Vec<_> = env::args_os().skip(1).collect();
    let command = args.first().and_then(|s| s.to_str()).unwrap_or("help");
    match command {
        "help" | "--help" | "-h" if args.len() <= 1 => {
            println!("raidctl — local offline snapshot tools\n  inspect FILE       parse saved GETCONFIG as JSON\n  cache-import FILE  save a validated, redacted report\n  cache-show [FILE]  show latest/file cached data with age and provenance\n  doctor             print local capabilities\nRAID_CACHE_DIR overrides ./data/cache. No network, downloads, hardware writes or live refresh commands in v0.1.");
            Ok(())
        }
        "inspect" if args.len() == 2 => {
            println!("{}", parse(&read_bounded(Path::new(&args[1]))?)?.json());
            Ok(())
        }
        "cache-import" if args.len() == 2 => import(Path::new(&args[1]), &cache_dir()),
        "cache-show" if args.len() <= 2 => {
            let file = if args.len() == 2 {
                PathBuf::from(&args[1])
            } else {
                let mut files = fs::read_dir(cache_dir())
                    .map_err(|e| e.to_string())?
                    .filter_map(Result::ok)
                    .map(|e| e.path())
                    .filter(|p| p.extension().is_some_and(|e| e == "cache"))
                    .collect::<Vec<_>>();
                files.sort();
                files
                    .pop()
                    .ok_or("No completed cached snapshots; import a saved report first")?
            };
            let (captured, report) = load_cache(&file)?;
            println!("{{\"source\":\"import\",\"live\":false,\"imported_unix\":{captured},\"age_seconds_since_import\":{},\"measurement_time\":null,\"snapshot\":{}}}",now().saturating_sub(captured),parse(&report)?.json());
            Ok(())
        }
        "doctor" if args.len() == 1 => {
            println!("{{\"os\":{},\"arch\":{},\"network\":false,\"live_refresh_implemented\":false,\"hardware_writes_implemented\":false,\"cache_dir\":{}}}",json_string(env::consts::OS),json_string(env::consts::ARCH),json_string(&cache_dir().to_string_lossy()));
            Ok(())
        }
        _ => Err("Unknown command/arguments. Run raidctl help. No operation performed.".into()),
    }
}
fn main() {
    if let Err(error) = run() {
        eprintln!("Error: {error}");
        std::process::exit(1);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn corrupt_cache_is_rejected() {
        let dir = env::temp_dir().join(format!("raidctl-corrupt-{}", std::process::id()));
        fs::create_dir_all(&dir).unwrap();
        let file = dir.join("bad.cache");
        fs::write(&file, "RAID_CACHE_V1\nsource=import\ncaptured_unix=no\n\nx").unwrap();
        assert!(load_cache(&file).is_err());
        fs::remove_file(file).unwrap();
        fs::remove_dir(dir).unwrap();
    }
    #[test]
    fn import_roundtrip_preserves_provenance() {
        let dir = env::temp_dir().join(format!("raidctl-roundtrip-{}", std::process::id()));
        fs::create_dir_all(&dir).unwrap();
        let fixture =
            Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/controller-empty.txt");
        import(&fixture, &dir).unwrap();
        let file = fs::read_dir(&dir).unwrap().next().unwrap().unwrap().path();
        let (_, report) = load_cache(&file).unwrap();
        assert_eq!(parse(&report).unwrap().lanes.len(), 16);
        fs::remove_file(file).unwrap();
        fs::remove_dir(dir).unwrap();
    }
}
