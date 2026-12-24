use std::collections::BTreeMap;

pub const MAX_REPORT_BYTES: u64 = 4 * 1024 * 1024;

#[derive(Debug)]
pub struct Snapshot {
    pub fields: BTreeMap<String, String>,
    pub lanes: Vec<[String; 5]>,
    pub no_physical_disks: bool,
    pub sensors: Vec<TemperatureSensor>,
    pub backup_unit: BTreeMap<String, String>,
}

#[derive(Debug)]
pub struct TemperatureSensor {
    pub id: &'static str,
    pub value_c: Option<f64>,
    pub threshold_c: Option<f64>,
    pub reported_status: Option<String>,
}

fn celsius(value: &str) -> Option<f64> {
    let (number, unit) = value.trim().split_once(char::is_whitespace)?;
    let unit = unit.trim().strip_prefix("deg ").unwrap_or(unit.trim());
    if !(unit == "C" || unit.starts_with("C/") || unit.starts_with("C ")) {
        return None;
    }
    let number = number.parse::<f64>().ok()?;
    number.is_finite().then_some(number)
}

fn reported_temperature_status(value: &str) -> Option<String> {
    Some(value.split_once('(')?.1.split_once(')')?.0.to_owned())
}

pub fn parse(text: &str) -> Result<Snapshot, String> {
    if text.len() as u64 > MAX_REPORT_BYTES {
        return Err("Report exceeds 4 MiB".into());
    }
    let count = text
        .lines()
        .find_map(|line| {
            line.trim()
                .strip_prefix("Controllers found:")?
                .trim()
                .parse::<u32>()
                .ok()
        })
        .ok_or("Missing controller count")?;
    if count != 1 {
        return Err(format!(
            "Expected one controller, found {count}; multi-controller selection is not implemented"
        ));
    }
    if !text
        .lines()
        .any(|l| l.trim() == "Command completed successfully.")
    {
        return Err("Incomplete or unsuccessful ARCCONF response".into());
    }
    let mut snapshot = Snapshot {
        fields: BTreeMap::new(),
        lanes: Vec::new(),
        no_physical_disks: text
            .lines()
            .any(|l| l.trim() == "No physical drives attached"),
        sensors: vec![
            TemperatureSensor {
                id: "controller",
                value_c: None,
                threshold_c: None,
                reported_status: None,
            },
            TemperatureSensor {
                id: "supercap",
                value_c: None,
                threshold_c: None,
                reported_status: None,
            },
        ],
        backup_unit: BTreeMap::new(),
    };
    let mut connector: Option<String> = None;
    let mut lane: Option<String> = None;
    let mut channel: Option<String> = None;
    let mut device: Option<String> = None;
    let mut section = "controller";
    for raw in text.lines() {
        let line = raw.trim();
        match line {
            "Controller Cache Backup Unit Information" => section = "backup",
            "Supercap Information" => section = "supercap",
            "Connector information"
            | "Logical device information"
            | "Physical Device information" => section = "other",
            _ => {}
        }
        if let Some(value) = line.strip_prefix("Connector #") {
            if value.parse::<u32>().is_ok() {
                connector = Some(format!("CN{value}"));
            }
        }
        if line == "Logical device information" || line == "Physical Device information" {
            connector = None;
        }
        if let Some(value) = line.strip_prefix("Lane #") {
            lane = Some(value.to_owned());
            channel = None;
            device = None;
        }
        if let Some((key, value)) = line.split_once(':') {
            let (key, value) = (key.trim(), value.trim());
            if section == "controller" && key == "Temperature" {
                snapshot.sensors[0].value_c = celsius(value);
                snapshot.sensors[0].reported_status = reported_temperature_status(value);
            }
            if section == "backup" || section == "supercap" {
                if matches!(
                    key,
                    "Overall Backup Unit Status"
                        | "Backup Unit Type"
                        | "Supercap Status"
                        | "Non-Volatile Storage Status"
                        | "Health"
                        | "Charge Level"
                        | "Voltage(Present/Max)"
                        | "Learn Status"
                ) {
                    snapshot
                        .backup_unit
                        .entry(key.to_owned())
                        .or_insert(value.to_owned());
                }
                if key == "Supercap Status" {
                    snapshot.sensors[1].reported_status = Some(value.to_owned());
                }
            }
            if section == "supercap" {
                match key {
                    "Current Temperature" => snapshot.sensors[1].value_c = celsius(value),
                    "Threshold Temperature" => snapshot.sensors[1].threshold_c = celsius(value),
                    _ => {}
                }
            }
            if matches!(
                key,
                "Controller Model"
                    | "Controller Status"
                    | "Controller Mode"
                    | "Temperature"
                    | "Firmware"
                    | "Driver"
                    | "Global Max SAS Phy Link Rate"
                    | "Logical devices/Failed/Degraded"
                    | "Installed memory"
            ) && (key != "Temperature" || section == "controller")
            {
                snapshot
                    .fields
                    .entry(key.to_owned())
                    .or_insert(value.to_owned());
            }
            if connector.is_none() {
                continue;
            }
            match key {
                "Channel ID" => channel = Some(value.to_owned()),
                "Device ID" => device = Some(value.to_owned()),
                "PHY Identifier" => {
                    if let (Some(c), Some(l), Some(ch), Some(d)) =
                        (&connector, &lane, &channel, &device)
                    {
                        snapshot.lanes.push([
                            c.clone(),
                            l.clone(),
                            ch.clone(),
                            d.clone(),
                            value.to_owned(),
                        ]);
                    }
                }
                _ => {}
            }
        }
    }
    if !snapshot.fields.contains_key("Controller Model")
        || !snapshot.fields.contains_key("Controller Status")
    {
        return Err(
            "Missing controller model/status; LIST output is not a GETCONFIG snapshot".into(),
        );
    }
    Ok(snapshot)
}

pub fn redact(text: &str) -> String {
    text.lines()
        .filter(|line| {
            let lower = line.to_ascii_lowercase();
            !["serial", "wwn", "sas address", "world wide", "mac address"]
                .iter()
                .any(|key| lower.contains(key))
        })
        .collect::<Vec<_>>()
        .join("\n")
        + "\n"
}

pub fn json_string(value: &str) -> String {
    let mut out = String::from("\"");
    for c in value.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if c < ' ' => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

impl Snapshot {
    pub fn json(&self) -> String {
        let fields = self
            .fields
            .iter()
            .map(|(k, v)| format!("{}:{}", json_string(k), json_string(v)))
            .collect::<Vec<_>>()
            .join(",");
        let lanes = self
            .lanes
            .iter()
            .map(|row| {
                format!(
                    "[{}]",
                    row.iter()
                        .map(|v| json_string(v))
                        .collect::<Vec<_>>()
                        .join(",")
                )
            })
            .collect::<Vec<_>>()
            .join(",");
        let optional_number = |value: Option<f64>| {
            value
                .map(|n| n.to_string())
                .unwrap_or_else(|| "null".into())
        };
        let sensors = self.sensors.iter().map(|sensor| format!(
            "{{\"id\":{},\"unit\":\"C\",\"value\":{},\"threshold\":{},\"reported_status\":{}}}",
            json_string(sensor.id), optional_number(sensor.value_c), optional_number(sensor.threshold_c),
            sensor.reported_status.as_ref().map(|s|json_string(s)).unwrap_or_else(||"null".into())
        )).collect::<Vec<_>>().join(",");
        let backup = self
            .backup_unit
            .iter()
            .map(|(k, v)| format!("{}:{}", json_string(k), json_string(v)))
            .collect::<Vec<_>>()
            .join(",");
        format!("{{\"schema\":1,\"fields\":{{{fields}}},\"lanes\":[{lanes}],\"no_physical_disks\":{},\"sensors\":[{sensors}],\"backup_unit\":{{{backup}}}}}",self.no_physical_disks)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const FIXTURE: &str = include_str!("../tests/fixtures/controller-empty.txt");
    #[test]
    fn real_empty_controller() {
        let s = parse(FIXTURE).unwrap();
        assert_eq!(s.fields["Controller Status"], "Optimal");
        assert!(s.no_physical_disks);
        assert_eq!(s.lanes.len(), 16);
        assert_eq!(s.lanes[0], ["CN0", "0", "0", "0", "11"]);
        assert_eq!(s.lanes[15], ["CN3", "3", "0", "15", "1"]);
    }
    #[test]
    fn rejects_failed_partial_and_list() {
        for report in [
            "Controllers found: 0\nCommand completed successfully.",
            "Controllers found: 1\nController Status : Optimal",
            "Controllers found: 1\nCommand completed successfully.",
        ] {
            assert!(parse(report).is_err());
        }
    }
    #[test]
    fn never_reports_invented_lanes() {
        let s=parse("Controllers found: 1\nController Model : test\nController Status : Failed\nCommand completed successfully.").unwrap();
        assert!(s.lanes.is_empty());
        assert!(!s.no_physical_disks);
    }
    #[test]
    fn redacts_identifiers() {
        let output =
            redact("Serial number : private\nSAS Address : private\nController Status : Optimal\n");
        assert!(!output.contains("private"));
        assert!(output.contains("Optimal"));
    }
    #[test]
    fn escapes_json() {
        assert_eq!(json_string("a\"\\\n\u{1}"), "\"a\\\"\\\\\\n\\u0001\"");
    }
    #[test]
    fn temperatures_have_separate_sources_and_thresholds() {
        let s = parse(FIXTURE).unwrap();
        assert_eq!(s.sensors[0].value_c, Some(40.0));
        assert_eq!(s.sensors[0].threshold_c, None);
        assert_eq!(s.sensors[0].reported_status.as_deref(), Some("Normal"));
        assert_eq!(s.sensors[1].value_c, Some(42.0));
        assert_eq!(s.sensors[1].threshold_c, Some(55.0));
        assert_eq!(s.backup_unit["Health"], "91 percent");
        assert_eq!(s.backup_unit["Charge Level"], "100 percent");
    }
    #[test]
    fn disk_temperature_is_not_controller_temperature() {
        let report="Controllers found: 1\nController Model : test\nController Status : Optimal\nPhysical Device information\nTemperature : 70 C\nCurrent Temperature : 80 deg C\nCommand completed successfully.";
        let s = parse(report).unwrap();
        assert!(s.sensors.iter().all(|s| s.value_c.is_none()));
        assert!(!s.fields.contains_key("Temperature"));
    }
    #[test]
    fn unavailable_or_wrong_units_never_become_zero() {
        for input in ["N/A", "104 F", "NaN C", "inf C", ""] {
            assert_eq!(celsius(input), None);
        }
        assert_eq!(celsius("-5 deg C"), Some(-5.0));
        assert_eq!(celsius("42.5 C/108 F (Normal)"), Some(42.5));
    }
}
