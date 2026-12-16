use std::io::{BufRead, BufReader, Write};
use std::net::{Ipv4Addr, SocketAddr, SocketAddrV4, TcpListener, TcpStream, UdpSocket};
use std::thread;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

pub const DEFAULT_UDP_PORT: u16 = 45890;
pub const DEFAULT_TCP_PORT: u16 = 45891;
pub const MDNS_ADDR: &str = "224.0.0.251";
pub const MDNS_PORT: u16 = 5353;
pub const PING_PREFIX: &str = "TRAYDROP_PING:";
pub const PONG_PREFIX: &str = "TRAYDROP_PONG:";

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProbeMethod {
    UdpUnicast,
    UdpBroadcast,
    MdnsMulticast,
    TcpDirect,
}

impl ProbeMethod {
    pub fn as_str(&self) -> &'static str {
        match self {
            Self::UdpUnicast => "udp_unicast",
            Self::UdpBroadcast => "udp_broadcast",
            Self::MdnsMulticast => "mdns_multicast",
            Self::TcpDirect => "tcp",
        }
    }

    pub fn label(&self) -> &'static str {
        match self {
            Self::UdpUnicast => "UDP Unicast",
            Self::UdpBroadcast => "UDP Broadcast",
            Self::MdnsMulticast => "mDNS Multicast",
            Self::TcpDirect => "TCP Direct",
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProbeOutcome {
    pub method: ProbeMethod,
    pub success: bool,
    pub rtt_ms: Option<u64>,
    pub peer_host: Option<String>,
    pub detail: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum IsolationDiagnosis {
    AllReachable,
    MulticastFiltered,
    L2ClientIsolation,
    PartialReachability,
    AllFailed,
}

impl IsolationDiagnosis {
    pub fn summary(&self) -> &'static str {
        match self {
            Self::AllReachable => "All probe paths reachable (no L2/multicast isolation detected).",
            Self::MulticastFiltered => {
                "Unicast/TCP succeeded, but broadcast/mDNS failed (multicast filtering or IGMP snooping)."
            }
            Self::L2ClientIsolation => {
                "All direct and multicast probes failed (likely AP/L2 client isolation or firewall)."
            }
            Self::PartialReachability => {
                "Mixed probe results; check host firewall rules or port bindings."
            }
            Self::AllFailed => "All probes failed; verify peer is listening and on the same subnet.",
        }
    }
}

pub fn build_ping_packet(nonce: &str, method: &str) -> String {
    format!("{PING_PREFIX}{nonce}:{method}")
}

pub fn parse_ping_packet(raw: &str) -> Option<(&str, &str)> {
    let rest = raw.trim().strip_prefix(PING_PREFIX)?;
    let (nonce, method) = rest.split_once(':')?;
    if nonce.is_empty() || method.is_empty() {
        return None;
    }
    Some((nonce, method))
}

pub fn build_pong_packet(nonce: &str, method: &str, host: &str) -> String {
    format!("{PONG_PREFIX}{nonce}:{method}:{host}")
}

pub fn parse_pong_packet(raw: &str) -> Option<(&str, &str, &str)> {
    let rest = raw.trim().strip_prefix(PONG_PREFIX)?;
    let mut parts = rest.splitn(3, ':');
    let nonce = parts.next()?;
    let method = parts.next()?;
    let host = parts.next()?;
    if nonce.is_empty() || method.is_empty() || host.is_empty() {
        return None;
    }
    Some((nonce, method, host))
}

pub fn diagnose_isolation(outcomes: &[ProbeOutcome]) -> IsolationDiagnosis {
    if outcomes.is_empty() {
        return IsolationDiagnosis::AllFailed;
    }

    let any_ok = outcomes.iter().any(|o| o.success);
    if !any_ok {
        return IsolationDiagnosis::AllFailed;
    }

    let all_ok = outcomes.iter().all(|o| o.success);
    if all_ok {
        return IsolationDiagnosis::AllReachable;
    }

    let unicast_or_tcp_ok = outcomes
        .iter()
        .any(|o| o.success && matches!(o.method, ProbeMethod::UdpUnicast | ProbeMethod::TcpDirect));
    let multicast_or_bcast_ok = outcomes.iter().any(|o| {
        o.success
            && matches!(
                o.method,
                ProbeMethod::UdpBroadcast | ProbeMethod::MdnsMulticast
            )
    });

    if unicast_or_tcp_ok && !multicast_or_bcast_ok {
        return IsolationDiagnosis::MulticastFiltered;
    }

    if !unicast_or_tcp_ok && !multicast_or_bcast_ok {
        return IsolationDiagnosis::L2ClientIsolation;
    }

    IsolationDiagnosis::PartialReachability
}

fn generate_nonce(tag: &str) -> String {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0);
    format!("{tag}-{nanos}")
}

fn local_ip_for_target(target: SocketAddr) -> String {
    if let Ok(sock) = UdpSocket::bind("0.0.0.0:0") {
        if sock.connect(target).is_ok() {
            if let Ok(addr) = sock.local_addr() {
                return addr.ip().to_string();
            }
        }
    }
    "127.0.0.1".to_string()
}

pub fn handle_udp_datagram(socket: &UdpSocket, buf: &[u8], src: SocketAddr) {
    let Ok(raw) = std::str::from_utf8(buf) else {
        return;
    };
    let Some((nonce, method)) = parse_ping_packet(raw) else {
        return;
    };
    let local_ip = local_ip_for_target(src);
    let reply = build_pong_packet(nonce, method, &local_ip);
    let _ = socket.send_to(reply.as_bytes(), src);
}

pub fn handle_tcp_stream(mut stream: TcpStream) {
    let peer = stream.peer_addr().ok();
    let mut line = String::new();
    let mut reader = BufReader::new(match stream.try_clone() {
        Ok(s) => s,
        Err(_) => return,
    });
    if reader.read_line(&mut line).is_err() {
        return;
    }
    let Some((nonce, _method)) = parse_ping_packet(&line) else {
        return;
    };
    let local_ip = peer
        .map(local_ip_for_target)
        .unwrap_or_else(|| "127.0.0.1".to_string());
    let reply = format!("{}\n", build_pong_packet(nonce, "tcp", &local_ip));
    let _ = stream.write_all(reply.as_bytes());
    let _ = stream.flush();
}

pub fn run_listener(udp_port: u16, tcp_port: u16, mdns_enabled: bool) -> std::io::Result<()> {
    let udp_addr = SocketAddr::from(([0, 0, 0, 0], udp_port));
    let udp_socket = UdpSocket::bind(udp_addr)?;
    udp_socket.set_broadcast(true)?;

    let tcp_addr = SocketAddr::from(([0, 0, 0, 0], tcp_port));
    let tcp_listener = TcpListener::bind(tcp_addr)?;

    let mdns_socket = if mdns_enabled {
        let mdns_addr = SocketAddrV4::new(Ipv4Addr::UNSPECIFIED, MDNS_PORT);
        let sock = UdpSocket::bind(mdns_addr)?;
        let group: Ipv4Addr = MDNS_ADDR
            .parse()
            .map_err(|e| std::io::Error::new(std::io::ErrorKind::InvalidInput, e))?;
        sock.join_multicast_v4(&group, &Ipv4Addr::UNSPECIFIED)?;
        Some(sock)
    } else {
        None
    };

    let udp_handle = thread::spawn(move || {
        let mut buf = [0u8; 2048];
        while let Ok((len, src)) = udp_socket.recv_from(&mut buf) {
            handle_udp_datagram(&udp_socket, &buf[..len], src);
        }
    });

    let tcp_handle = thread::spawn(move || {
        for stream in tcp_listener.incoming() {
            match stream {
                Ok(s) => {
                    thread::spawn(move || handle_tcp_stream(s));
                }
                Err(_) => break,
            }
        }
    });

    let mdns_handle = mdns_socket.map(|sock| {
        thread::spawn(move || {
            let mut buf = [0u8; 2048];
            while let Ok((len, src)) = sock.recv_from(&mut buf) {
                handle_udp_datagram(&sock, &buf[..len], src);
            }
        })
    });

    let _ = udp_handle.join();
    let _ = tcp_handle.join();
    if let Some(h) = mdns_handle {
        let _ = h.join();
    }

    Ok(())
}

pub fn run_udp_probe(
    method: ProbeMethod,
    dest: SocketAddr,
    timeout_ms: u64,
    broadcast: bool,
) -> ProbeOutcome {
    let start = Instant::now();
    let socket = match UdpSocket::bind("0.0.0.0:0") {
        Ok(s) => s,
        Err(e) => {
            return ProbeOutcome {
                method,
                success: false,
                rtt_ms: None,
                peer_host: None,
                detail: format!("bind failed: {e}"),
            };
        }
    };

    if broadcast {
        if let Err(e) = socket.set_broadcast(true) {
            return ProbeOutcome {
                method,
                success: false,
                rtt_ms: None,
                peer_host: None,
                detail: format!("set_broadcast failed: {e}"),
            };
        }
    }

    if let Err(e) = socket.set_read_timeout(Some(Duration::from_millis(timeout_ms))) {
        return ProbeOutcome {
            method,
            success: false,
            rtt_ms: None,
            peer_host: None,
            detail: format!("set_read_timeout failed: {e}"),
        };
    }

    let nonce = generate_nonce(method.as_str());
    let packet = build_ping_packet(&nonce, method.as_str());
    if let Err(e) = socket.send_to(packet.as_bytes(), dest) {
        return ProbeOutcome {
            method,
            success: false,
            rtt_ms: None,
            peer_host: None,
            detail: format!("send_to {dest} failed: {e}"),
        };
    }

    let mut buf = [0u8; 2048];
    match socket.recv_from(&mut buf) {
        Ok((len, src)) => {
            let rtt = start.elapsed().as_millis() as u64;
            let raw = String::from_utf8_lossy(&buf[..len]);
            if let Some((resp_nonce, _resp_method, host)) = parse_pong_packet(&raw) {
                if resp_nonce == nonce {
                    return ProbeOutcome {
                        method,
                        success: true,
                        rtt_ms: Some(rtt),
                        peer_host: Some(host.to_string()),
                        detail: format!("pong from {src} ({host}) in {rtt}ms"),
                    };
                }
            }
            ProbeOutcome {
                method,
                success: false,
                rtt_ms: Some(rtt),
                peer_host: None,
                detail: format!("unexpected reply from {src}: {}", raw.trim()),
            }
        }
        Err(e) => ProbeOutcome {
            method,
            success: false,
            rtt_ms: None,
            peer_host: None,
            detail: format!("timeout/recv error: {e}"),
        },
    }
}

pub fn run_tcp_probe(dest: SocketAddr, timeout_ms: u64) -> ProbeOutcome {
    let method = ProbeMethod::TcpDirect;
    let start = Instant::now();
    let timeout = Duration::from_millis(timeout_ms);

    let mut stream = match TcpStream::connect_timeout(&dest, timeout) {
        Ok(s) => s,
        Err(e) => {
            return ProbeOutcome {
                method,
                success: false,
                rtt_ms: None,
                peer_host: None,
                detail: format!("connect {dest} failed: {e}"),
            };
        }
    };

    let _ = stream.set_read_timeout(Some(timeout));
    let _ = stream.set_write_timeout(Some(timeout));

    let nonce = generate_nonce(method.as_str());
    let packet = format!("{}\n", build_ping_packet(&nonce, method.as_str()));
    if let Err(e) = stream.write_all(packet.as_bytes()) {
        return ProbeOutcome {
            method,
            success: false,
            rtt_ms: None,
            peer_host: None,
            detail: format!("write failed: {e}"),
        };
    }
    let _ = stream.flush();

    let mut reader = BufReader::new(stream);
    let mut line = String::new();
    match reader.read_line(&mut line) {
        Ok(0) => ProbeOutcome {
            method,
            success: false,
            rtt_ms: None,
            peer_host: None,
            detail: "peer closed connection without pong".to_string(),
        },
        Ok(_) => {
            let rtt = start.elapsed().as_millis() as u64;
            if let Some((resp_nonce, _resp_method, host)) = parse_pong_packet(&line) {
                if resp_nonce == nonce {
                    return ProbeOutcome {
                        method,
                        success: true,
                        rtt_ms: Some(rtt),
                        peer_host: Some(host.to_string()),
                        detail: format!("pong from {dest} ({host}) in {rtt}ms"),
                    };
                }
            }
            ProbeOutcome {
                method,
                success: false,
                rtt_ms: Some(rtt),
                peer_host: None,
                detail: format!("unexpected tcp reply: {}", line.trim()),
            }
        }
        Err(e) => ProbeOutcome {
            method,
            success: false,
            rtt_ms: None,
            peer_host: None,
            detail: format!("read failed: {e}"),
        },
    }
}

pub fn run_probe_suite(
    target_ip: &str,
    udp_port: u16,
    tcp_port: u16,
    timeout_ms: u64,
) -> Vec<ProbeOutcome> {
    let mut outcomes = Vec::with_capacity(4);

    match target_ip.parse::<std::net::IpAddr>() {
        Ok(ip) => {
            outcomes.push(run_udp_probe(
                ProbeMethod::UdpUnicast,
                SocketAddr::new(ip, udp_port),
                timeout_ms,
                false,
            ));
        }
        Err(e) => {
            outcomes.push(ProbeOutcome {
                method: ProbeMethod::UdpUnicast,
                success: false,
                rtt_ms: None,
                peer_host: None,
                detail: format!("invalid target_ip '{target_ip}': {e}"),
            });
        }
    }

    let bcast_addr = SocketAddr::from(([255, 255, 255, 255], udp_port));
    outcomes.push(run_udp_probe(
        ProbeMethod::UdpBroadcast,
        bcast_addr,
        timeout_ms,
        true,
    ));

    match MDNS_ADDR.parse::<std::net::IpAddr>() {
        Ok(mdns_ip) => {
            outcomes.push(run_udp_probe(
                ProbeMethod::MdnsMulticast,
                SocketAddr::new(mdns_ip, MDNS_PORT),
                timeout_ms,
                false,
            ));
        }
        Err(e) => {
            outcomes.push(ProbeOutcome {
                method: ProbeMethod::MdnsMulticast,
                success: false,
                rtt_ms: None,
                peer_host: None,
                detail: format!("invalid mdns addr: {e}"),
            });
        }
    }

    match target_ip.parse::<std::net::IpAddr>() {
        Ok(ip) => {
            outcomes.push(run_tcp_probe(SocketAddr::new(ip, tcp_port), timeout_ms));
        }
        Err(e) => {
            outcomes.push(ProbeOutcome {
                method: ProbeMethod::TcpDirect,
                success: false,
                rtt_ms: None,
                peer_host: None,
                detail: format!("invalid target_ip '{target_ip}': {e}"),
            });
        }
    }

    outcomes
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ping_packet_roundtrip() -> Result<(), String> {
        let pkt = build_ping_packet("abc123", "udp_unicast");
        assert_eq!(pkt, "TRAYDROP_PING:abc123:udp_unicast");
        let (nonce, method) =
            parse_ping_packet(&pkt).ok_or_else(|| "failed to parse ping".to_string())?;
        assert_eq!(nonce, "abc123");
        assert_eq!(method, "udp_unicast");
        assert!(parse_ping_packet("INVALID:123").is_none());
        assert!(parse_ping_packet("TRAYDROP_PING::udp").is_none());
        Ok(())
    }

    #[test]
    fn pong_packet_roundtrip() -> Result<(), String> {
        let pkt = build_pong_packet("n1", "tcp", "192.168.1.42");
        assert_eq!(pkt, "TRAYDROP_PONG:n1:tcp:192.168.1.42");
        let (nonce, method, host) =
            parse_pong_packet(&pkt).ok_or_else(|| "failed to parse pong".to_string())?;
        assert_eq!(nonce, "n1");
        assert_eq!(method, "tcp");
        assert_eq!(host, "192.168.1.42");
        assert!(parse_pong_packet("TRAYDROP_PONG:n1:tcp").is_none());
        Ok(())
    }

    #[test]
    fn loopback_udp_and_tcp_probe() -> Result<(), String> {
        let udp_sock = UdpSocket::bind("127.0.0.1:0").map_err(|e| e.to_string())?;
        let udp_addr = udp_sock.local_addr().map_err(|e| e.to_string())?;
        let udp_handle = thread::spawn(move || {
            let mut buf = [0u8; 1024];
            if let Ok((len, src)) = udp_sock.recv_from(&mut buf) {
                handle_udp_datagram(&udp_sock, &buf[..len], src);
            }
        });

        let udp_outcome = run_udp_probe(ProbeMethod::UdpUnicast, udp_addr, 1000, false);
        let _ = udp_handle.join();
        if !udp_outcome.success {
            return Err(format!("udp probe failed: {}", udp_outcome.detail));
        }

        let tcp_listener = TcpListener::bind("127.0.0.1:0").map_err(|e| e.to_string())?;
        let tcp_addr = tcp_listener.local_addr().map_err(|e| e.to_string())?;
        let tcp_handle = thread::spawn(move || {
            if let Ok((stream, _)) = tcp_listener.accept() {
                handle_tcp_stream(stream);
            }
        });

        let tcp_outcome = run_tcp_probe(tcp_addr, 1000);
        let _ = tcp_handle.join();
        if !tcp_outcome.success {
            return Err(format!("tcp probe failed: {}", tcp_outcome.detail));
        }

        Ok(())
    }

    #[test]
    fn isolation_diagnosis_classification() {
        let ok = |method: ProbeMethod| ProbeOutcome {
            method,
            success: true,
            rtt_ms: Some(1),
            peer_host: Some("127.0.0.1".to_string()),
            detail: "ok".to_string(),
        };
        let fail = |method: ProbeMethod| ProbeOutcome {
            method,
            success: false,
            rtt_ms: None,
            peer_host: None,
            detail: "timeout".to_string(),
        };

        assert_eq!(
            diagnose_isolation(&[
                ok(ProbeMethod::UdpUnicast),
                ok(ProbeMethod::UdpBroadcast),
                ok(ProbeMethod::MdnsMulticast),
                ok(ProbeMethod::TcpDirect),
            ]),
            IsolationDiagnosis::AllReachable
        );

        assert_eq!(
            diagnose_isolation(&[
                ok(ProbeMethod::UdpUnicast),
                fail(ProbeMethod::UdpBroadcast),
                fail(ProbeMethod::MdnsMulticast),
                ok(ProbeMethod::TcpDirect),
            ]),
            IsolationDiagnosis::MulticastFiltered
        );

        assert_eq!(
            diagnose_isolation(&[
                fail(ProbeMethod::UdpUnicast),
                fail(ProbeMethod::UdpBroadcast),
                fail(ProbeMethod::MdnsMulticast),
                fail(ProbeMethod::TcpDirect),
            ]),
            IsolationDiagnosis::AllFailed
        );
    }
}
