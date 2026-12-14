//! Same workload as `../pion/src/main.pion`.

mod proto;

use std::net::{IpAddr, Ipv4Addr, SocketAddr, SocketAddrV4};

use proto::*;

fn fnv(mut h: u64, b: &[u8]) -> u64 {
    for &x in b {
        h = (h ^ x as u64).wrapping_mul(0x100000001B3);
    }
    h
}

fn main() {
    let n = 100_000u32;
    let local_ip = Ipv4Addr::new(192, 168, 1, 20);
    let ext_ip = Ipv4Addr::new(203, 0, 113, 7);
    let schema: Vec<String> = [
        "NewRemoteHost", "NewExternalPort", "NewProtocol", "NewInternalPort", "NewInternalClient",
        "NewEnabled", "NewPortMappingDescription", "NewLeaseDuration",
    ]
    .iter()
    .map(|s| s.to_string())
    .collect();
    let mut h: u64 = 0xcbf29ce484222325;
    let (mut pcp_ok, mut pmp_ok, mut upnp_ok) = (0u64, 0u64, 0u64);
    let mut port_sum: i64 = 0;
    for i in 0..n {
        let local_port = (1024 + i % 60000) as u16;
        let ext_port = (30000 + (i * 7) % 30000) as u16;
        let mut nonce = [0u8; 12];
        for (k, b) in nonce.iter_mut().enumerate() {
            *b = (((i >> ((k % 4) * 8)) as usize + k) & 255) as u8;
        }
        // PCP
        let req = PcpRequest::mapping(nonce, 17, local_port, local_ip, None, None, 3600).encode();
        h = fnv(h, &req);
        let r = PcpRequest::decode(&req).expect("pcp request");
        let md = r.map.expect("map");
        let assigned = MapData {
            nonce: md.nonce,
            protocol: md.protocol,
            local_port: md.local_port,
            external_port: ext_port,
            external_address: ext_ip.to_ipv6_mapped(),
        };
        let resp = PcpResponse {
            lifetime_seconds: 7200,
            epoch_time: i,
            map: Some(assigned),
        }
        .encode();
        h = fnv(h, &resp);
        let p = PcpResponse::decode(&resp).expect("pcp response");
        let m = p.map.expect("map");
        if m.nonce == nonce && m.protocol == 17 && m.local_port == local_port && m.external_port != 0 {
            m.external_address.to_ipv4_mapped().expect("v4");
            pcp_ok += 1;
            port_sum += m.external_port as i64 + p.lifetime_seconds as i64;
        }
        // NAT-PMP
        let preq = PmpRequest::Mapping {
            proto: MapProtocol::Tcp,
            local_port,
            external_port: 0,
            lifetime_seconds: 7200,
        }
        .encode();
        h = fnv(h, &preq);
        match PmpRequest::decode(&preq) {
            Some(PmpRequest::Mapping { proto, local_port: internal, lifetime_seconds, .. }) => {
                let resp = PmpResponse::PortMap {
                    proto,
                    epoch_time: i,
                    private_port: internal,
                    external_port: ext_port,
                    lifetime_seconds,
                }
                .encode();
                h = fnv(h, &resp);
                match PmpResponse::decode(&resp).expect("pmp response") {
                    PmpResponse::PortMap { proto: rp, private_port, external_port, lifetime_seconds: lt, .. } => {
                        if private_port == local_port && rp == MapProtocol::Tcp && external_port != 0 {
                            pmp_ok += 1;
                            port_sum += external_port as i64 + lt as i64;
                        }
                    }
                    _ => panic!("pmp"),
                }
            }
            _ => panic!("pmp request"),
        }
        let ea = PmpResponse::PublicAddress { epoch_time: i, public_ip: ext_ip }.encode();
        match PmpResponse::decode(&ea).expect("addr") {
            PmpResponse::PublicAddress { public_ip, .. } => port_sum += public_ip.octets()[3] as i64,
            _ => panic!("addr"),
        }
        // UPnP
        if i % 4 == 0 {
            let ssdp = format!("HTTP/1.1 200 OK\r\nCACHE-CONTROL: max-age=120\r\nST: urn:schemas-upnp-org:device:InternetGatewayDevice:1\r\nUSN: uuid:gw\r\nLOCATION: http://192.168.1.1:{}/rootDesc.xml\r\n\r\n", 5000 + i % 1000);
            let (addr, _path) = parse_search_result(&ssdp).expect("ssdp");
            port_sum += addr.port() as i64;
            let soap = format_add_port_mapping_message(
                &schema,
                "UDP",
                ext_port,
                SocketAddr::V4(SocketAddrV4::new(local_ip, local_port)),
                7200,
                "iroh-portmap",
            );
            h = fnv(h, soap.as_bytes());
            let answer = format!("<?xml version=\"1.0\"?>\n<s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\" s:encodingStyle=\"http://schemas.xmlsoap.org/soap/encoding/\"><s:Body><u:GetExternalIPAddressResponse xmlns:u=\"urn:schemas-upnp-org:service:WANIPConnection:1\"><NewExternalIPAddress>203.0.113.{}</NewExternalIPAddress></u:GetExternalIPAddressResponse></s:Body></s:Envelope>", i % 250);
            match parse_get_external_ip_response(answer) {
                Some(IpAddr::V4(ip)) => {
                    upnp_ok += 1;
                    port_sum += ip.octets()[3] as i64;
                }
                _ => panic!("soap"),
            }
        }
    }
    println!("pcp={} natpmp={} upnp={} sum={}", pcp_ok, pmp_ok, upnp_ok, port_sum);
    println!("checksum={}", h);
}
