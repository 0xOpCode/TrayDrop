use std::env;
use std::process::ExitCode;

use traydrop_probe::{
    diagnose_isolation, run_listener, run_probe_suite, DEFAULT_TCP_PORT, DEFAULT_UDP_PORT,
};

fn print_help() {
    println!(
        "traydrop_probe - L2/LAN reachability & multicast isolation probe\n\
         \n\
         USAGE:\n\
           traydrop_probe --listen [--udp-port N] [--tcp-port N] [--no-mdns]\n\
           traydrop_probe --probe <peer_ip> [--udp-port N] [--tcp-port N] [--timeout-ms N]\n\
           traydrop_probe --help\n\
         \n\
         DEFAULTS:\n\
           --udp-port   {DEFAULT_UDP_PORT}\n\
           --tcp-port   {DEFAULT_TCP_PORT}\n\
           --timeout-ms 1500"
    );
}

fn parse_u16_arg(args: &[String], idx: &mut usize, flag: &str) -> Result<u16, String> {
    *idx += 1;
    let val = args
        .get(*idx)
        .ok_or_else(|| format!("missing value for {flag}"))?;
    val.parse::<u16>()
        .map_err(|e| format!("invalid {flag} '{val}': {e}"))
}

fn parse_u64_arg(args: &[String], idx: &mut usize, flag: &str) -> Result<u64, String> {
    *idx += 1;
    let val = args
        .get(*idx)
        .ok_or_else(|| format!("missing value for {flag}"))?;
    val.parse::<u64>()
        .map_err(|e| format!("invalid {flag} '{val}': {e}"))
}

fn run() -> Result<(), String> {
    let args: Vec<String> = env::args().collect();
    if args.len() <= 1 {
        print_help();
        return Ok(());
    }

    let mut listen_mode = false;
    let mut probe_ip: Option<String> = None;
    let mut udp_port = DEFAULT_UDP_PORT;
    let mut tcp_port = DEFAULT_TCP_PORT;
    let mut mdns_enabled = true;
    let mut timeout_ms: u64 = 1500;

    let mut i = 1;
    while i < args.len() {
        match args[i].as_str() {
            "--help" | "-h" => {
                print_help();
                return Ok(());
            }
            "--listen" => {
                listen_mode = true;
            }
            "--probe" => {
                i += 1;
                let ip = args
                    .get(i)
                    .ok_or_else(|| "missing <peer_ip> after --probe".to_string())?;
                probe_ip = Some(ip.clone());
            }
            "--udp-port" => {
                udp_port = parse_u16_arg(&args, &mut i, "--udp-port")?;
            }
            "--tcp-port" => {
                tcp_port = parse_u16_arg(&args, &mut i, "--tcp-port")?;
            }
            "--no-mdns" => {
                mdns_enabled = false;
            }
            "--timeout-ms" => {
                timeout_ms = parse_u64_arg(&args, &mut i, "--timeout-ms")?;
            }
            other => {
                return Err(format!("unknown argument: {other}"));
            }
        }
        i += 1;
    }

    if listen_mode && probe_ip.is_some() {
        return Err("cannot specify both --listen and --probe".to_string());
    }

    if listen_mode {
        println!(
            "Listening on UDP:{udp_port}, TCP:{tcp_port}, mDNS:{}",
            if mdns_enabled { "on" } else { "off" }
        );
        run_listener(udp_port, tcp_port, mdns_enabled).map_err(|e| e.to_string())?;
        return Ok(());
    }

    if let Some(ip) = probe_ip {
        println!("Probing {ip} (udp={udp_port}, tcp={tcp_port}, timeout={timeout_ms}ms)...");
        let outcomes = run_probe_suite(&ip, udp_port, tcp_port, timeout_ms);
        for o in &outcomes {
            let status = if o.success { "PASS" } else { "FAIL" };
            println!("  [{status}] {:<15} {}", o.method.label(), o.detail);
        }
        let diag = diagnose_isolation(&outcomes);
        println!("Diagnosis: {}", diag.summary());
        return Ok(());
    }

    print_help();
    Ok(())
}

fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("error: {e}");
            ExitCode::FAILURE
        }
    }
}
