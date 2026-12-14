//! portmapper 0.19.3 (`nat_pmp/protocol`, `pcp/protocol`) and igd-next
//! 0.17.1 (`common/messages.rs`, `common/parsing.rs`) code, copied verbatim
//! apart from error types (plain enums instead of `n0_error`) and one fix:
//! the test-only NAT-PMP response encoder always wrote the UDP opcode; it
//! writes the response's own protocol here, as a gateway does.

use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr};

// ---- NAT-PMP ---------------------------------------------------------------

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MapProtocol {
    Udp = 1,
    Tcp = 2,
}

#[derive(Debug, PartialEq, Eq)]
pub enum PmpRequest {
    ExternalAddress,
    Mapping {
        proto: MapProtocol,
        local_port: u16,
        external_port: u16,
        lifetime_seconds: u32,
    },
}

impl PmpRequest {
    pub fn encode(&self) -> Vec<u8> {
        match self {
            PmpRequest::ExternalAddress => vec![0, 0],
            PmpRequest::Mapping {
                proto,
                local_port,
                external_port,
                lifetime_seconds,
            } => {
                let mut buf = vec![0, *proto as u8];
                buf.push(0);
                buf.push(0);
                buf.extend_from_slice(&local_port.to_be_bytes());
                buf.extend_from_slice(&external_port.to_be_bytes());
                buf.extend_from_slice(&lifetime_seconds.to_be_bytes());
                buf
            }
        }
    }

    pub fn decode(buf: &[u8]) -> Option<Self> {
        if buf.len() < 2 || buf[0] != 0 {
            return None;
        }
        match buf[1] {
            0 => Some(PmpRequest::ExternalAddress),
            op @ (1 | 2) if buf.len() == 12 => Some(PmpRequest::Mapping {
                proto: if op == 1 { MapProtocol::Udp } else { MapProtocol::Tcp },
                local_port: u16::from_be_bytes(buf[4..6].try_into().unwrap()),
                external_port: u16::from_be_bytes(buf[6..8].try_into().unwrap()),
                lifetime_seconds: u32::from_be_bytes(buf[8..12].try_into().unwrap()),
            }),
            _ => None,
        }
    }
}

#[derive(Debug, PartialEq, Eq)]
pub enum PmpResponse {
    PublicAddress { epoch_time: u32, public_ip: Ipv4Addr },
    PortMap {
        proto: MapProtocol,
        epoch_time: u32,
        private_port: u16,
        external_port: u16,
        lifetime_seconds: u32,
    },
}

#[derive(Debug)]
pub enum PmpError {
    Malformed,
    NotAResponse,
    InvalidOpcode,
    InvalidVersion,
    InvalidResultCode,
    ErrorCode(u16),
}

impl PmpResponse {
    pub const MIN_SIZE: usize = 12;
    pub const MAX_SIZE: usize = 16;
    pub const RESPONSE_INDICATOR: u8 = 1u8 << 7;

    fn decode_map(buf: &[u8], proto: MapProtocol) -> Result<Self, PmpError> {
        if buf.len() != Self::MAX_SIZE {
            return Err(PmpError::Malformed);
        }
        Ok(PmpResponse::PortMap {
            proto,
            epoch_time: u32::from_be_bytes(buf[4..8].try_into().expect("len")),
            private_port: u16::from_be_bytes(buf[8..10].try_into().expect("len")),
            external_port: u16::from_be_bytes(buf[10..12].try_into().expect("len")),
            lifetime_seconds: u32::from_be_bytes(buf[12..16].try_into().expect("len")),
        })
    }

    pub fn decode(buf: &[u8]) -> Result<Self, PmpError> {
        if buf.len() < Self::MIN_SIZE || buf.len() > Self::MAX_SIZE {
            return Err(PmpError::Malformed);
        }
        if buf[0] != 0 {
            return Err(PmpError::InvalidVersion);
        }
        let opcode = buf[1];
        if opcode & Self::RESPONSE_INDICATOR != Self::RESPONSE_INDICATOR {
            return Err(PmpError::NotAResponse);
        }
        let opcode = opcode & !Self::RESPONSE_INDICATOR;
        if opcode > 2 {
            return Err(PmpError::InvalidOpcode);
        }
        let result = u16::from_be_bytes(buf[2..4].try_into().expect("len"));
        if result > 5 {
            return Err(PmpError::InvalidResultCode);
        }
        if result != 0 {
            return Err(PmpError::ErrorCode(result));
        }
        match opcode {
            0 => {
                let ip_bytes: [u8; 4] = buf[8..12].try_into().expect("len");
                Ok(PmpResponse::PublicAddress {
                    epoch_time: u32::from_be_bytes(buf[4..8].try_into().expect("len")),
                    public_ip: ip_bytes.into(),
                })
            }
            1 => Self::decode_map(buf, MapProtocol::Udp),
            _ => Self::decode_map(buf, MapProtocol::Tcp),
        }
    }

    pub fn encode(&self) -> Vec<u8> {
        match self {
            PmpResponse::PublicAddress {
                epoch_time,
                public_ip,
            } => {
                let mut buf = Vec::with_capacity(Self::MIN_SIZE);
                buf.push(0);
                buf.push(Self::RESPONSE_INDICATOR);
                buf.extend_from_slice(&0u16.to_be_bytes());
                buf.extend_from_slice(&epoch_time.to_be_bytes());
                buf.extend_from_slice(&public_ip.octets());
                buf
            }
            PmpResponse::PortMap {
                proto,
                epoch_time,
                private_port,
                external_port,
                lifetime_seconds,
            } => {
                let mut buf = Vec::with_capacity(Self::MAX_SIZE);
                buf.push(0);
                buf.push(Self::RESPONSE_INDICATOR | *proto as u8);
                buf.extend_from_slice(&0u16.to_be_bytes());
                buf.extend_from_slice(&epoch_time.to_be_bytes());
                buf.extend_from_slice(&private_port.to_be_bytes());
                buf.extend_from_slice(&external_port.to_be_bytes());
                buf.extend_from_slice(&lifetime_seconds.to_be_bytes());
                buf
            }
        }
    }
}

// ---- PCP -------------------------------------------------------------------

#[derive(Debug, PartialEq, Eq, Clone)]
pub struct MapData {
    pub nonce: [u8; 12],
    pub protocol: u8,
    pub local_port: u16,
    pub external_port: u16,
    pub external_address: Ipv6Addr,
}

impl MapData {
    pub const ENCODED_SIZE: usize = 36;

    pub fn encode(&self) -> [u8; Self::ENCODED_SIZE] {
        let mut buf = [0; Self::ENCODED_SIZE];
        buf[0..12].copy_from_slice(&self.nonce);
        buf[12] = self.protocol;
        buf[16..18].copy_from_slice(&self.local_port.to_be_bytes());
        buf[18..20].copy_from_slice(&self.external_port.to_be_bytes());
        buf[20..].copy_from_slice(&self.external_address.octets());
        buf
    }

    pub fn decode(buf: &[u8]) -> Option<Self> {
        if buf.len() < Self::ENCODED_SIZE {
            return None;
        }
        let protocol = buf[12];
        if protocol != 17 && protocol != 6 {
            return None;
        }
        let external_addr_bytes: [u8; 16] = buf[20..36].try_into().expect("size");
        Some(MapData {
            nonce: buf[..12].try_into().expect("size"),
            protocol,
            local_port: u16::from_be_bytes(buf[16..18].try_into().expect("size")),
            external_port: u16::from_be_bytes(buf[18..20].try_into().expect("size")),
            external_address: Ipv6Addr::from(external_addr_bytes),
        })
    }
}

#[derive(Debug, PartialEq, Eq)]
pub struct PcpRequest {
    pub lifetime_seconds: u32,
    pub client_addr: Ipv6Addr,
    pub map: Option<MapData>,
}

impl PcpRequest {
    pub fn mapping(
        nonce: [u8; 12],
        protocol: u8,
        local_port: u16,
        local_ip: Ipv4Addr,
        preferred_external_port: Option<u16>,
        preferred_external_address: Option<Ipv4Addr>,
        lifetime_seconds: u32,
    ) -> PcpRequest {
        PcpRequest {
            lifetime_seconds,
            client_addr: local_ip.to_ipv6_mapped(),
            map: Some(MapData {
                nonce,
                protocol,
                local_port,
                external_port: preferred_external_port.unwrap_or_default(),
                external_address: preferred_external_address
                    .unwrap_or(Ipv4Addr::UNSPECIFIED)
                    .to_ipv6_mapped(),
            }),
        }
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut buf = Vec::with_capacity(24 + MapData::ENCODED_SIZE);
        buf.push(2);
        buf.push(if self.map.is_some() { 1 } else { 0 });
        buf.push(0);
        buf.push(0);
        buf.extend_from_slice(&self.lifetime_seconds.to_be_bytes());
        buf.extend_from_slice(&self.client_addr.octets());
        if let Some(m) = &self.map {
            buf.extend_from_slice(&m.encode());
        }
        buf
    }

    pub fn decode(buf: &[u8]) -> Option<Self> {
        if buf.len() < 24 || buf[0] != 2 {
            return None;
        }
        let local_ip_bytes: [u8; 16] = buf[8..24].try_into().unwrap();
        let map = match buf[1] {
            0 => None,
            1 => Some(MapData::decode(&buf[24..])?),
            _ => return None,
        };
        Some(Self {
            lifetime_seconds: u32::from_be_bytes(buf[4..8].try_into().unwrap()),
            client_addr: local_ip_bytes.into(),
            map,
        })
    }
}

#[derive(Debug, PartialEq, Eq)]
pub struct PcpResponse {
    pub lifetime_seconds: u32,
    pub epoch_time: u32,
    pub map: Option<MapData>,
}

#[derive(Debug)]
pub enum PcpError {
    Malformed,
    NotAResponse,
    InvalidOpcode,
    InvalidVersion,
    InvalidResultCode,
    InvalidOpcodeData,
    ErrorCode(u8),
}

impl PcpResponse {
    pub const MAX_SIZE: usize = 1100;
    pub const MIN_SIZE: usize = 24;
    pub const RESPONSE_INDICATOR: u8 = 1u8 << 7;

    pub fn decode(buf: &[u8]) -> Result<Self, PcpError> {
        if !(Self::MIN_SIZE <= buf.len() && buf.len() <= Self::MAX_SIZE) {
            return Err(PcpError::Malformed);
        }
        if buf[0] != 2 {
            return Err(PcpError::InvalidVersion);
        }
        let opcode = buf[1];
        if opcode & Self::RESPONSE_INDICATOR != Self::RESPONSE_INDICATOR {
            return Err(PcpError::NotAResponse);
        }
        let opcode = opcode & !Self::RESPONSE_INDICATOR;
        if opcode > 1 {
            return Err(PcpError::InvalidOpcode);
        }
        let result = buf[3];
        if result > 13 {
            return Err(PcpError::InvalidResultCode);
        }
        if result != 0 {
            return Err(PcpError::ErrorCode(result));
        }
        let lifetime_seconds = u32::from_be_bytes(buf[4..8].try_into().expect("len"));
        let epoch_time = u32::from_be_bytes(buf[8..12].try_into().expect("len"));
        let map = if opcode == 0 {
            None
        } else {
            Some(MapData::decode(&buf[24..]).ok_or(PcpError::InvalidOpcodeData)?)
        };
        Ok(PcpResponse {
            lifetime_seconds,
            epoch_time,
            map,
        })
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut buf = Vec::with_capacity(Self::MIN_SIZE);
        buf.push(2);
        buf.push(Self::RESPONSE_INDICATOR | if self.map.is_some() { 1 } else { 0 });
        buf.push(0);
        buf.push(0);
        buf.extend_from_slice(&self.lifetime_seconds.to_be_bytes());
        buf.extend_from_slice(&self.epoch_time.to_be_bytes());
        for _ in 12..Self::MIN_SIZE {
            buf.push(0)
        }
        if let Some(m) = &self.map {
            buf.extend_from_slice(&m.encode());
        }
        buf
    }
}

// ---- igd-next --------------------------------------------------------------

const MESSAGE_HEAD: &str = r#"<?xml version="1.0"?>
<s:Envelope s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/" xmlns:s="http://schemas.xmlsoap.org/soap/envelope/">
<s:Body>"#;

const MESSAGE_TAIL: &str = r#"</s:Body>
</s:Envelope>"#;

fn format_message(body: String) -> String {
    format!("{MESSAGE_HEAD}{body}{MESSAGE_TAIL}")
}

pub fn format_add_port_mapping_message(
    schema: &[String],
    protocol: &str,
    external_port: u16,
    local_addr: SocketAddr,
    lease_duration: u32,
    description: &str,
) -> String {
    let args = schema
        .iter()
        .filter_map(|argument| {
            let value = match argument.as_str() {
                "NewEnabled" => 1.to_string(),
                "NewExternalPort" => external_port.to_string(),
                "NewInternalClient" => local_addr.ip().to_string(),
                "NewInternalPort" => local_addr.port().to_string(),
                "NewLeaseDuration" => lease_duration.to_string(),
                "NewPortMappingDescription" => description.to_string(),
                "NewProtocol" => protocol.to_string(),
                "NewRemoteHost" => "".to_string(),
                _ => return None,
            };
            Some(format!("<{argument}>{value}</{argument}>",))
        })
        .collect::<Vec<_>>()
        .join("\n");

    format_message(format!(
        r#"<u:AddPortMapping xmlns:u="urn:schemas-upnp-org:service:WANIPConnection:1">
        {args}
        </u:AddPortMapping>"#
    ))
}

pub fn parse_search_result(text: &str) -> Option<(SocketAddr, String)> {
    for line in text.lines() {
        let line = line.trim();
        if line.to_ascii_lowercase().starts_with("location:") {
            if let Some(colon) = line.find(':') {
                let url_text = &line[colon + 1..].trim();
                let url = url::Url::parse(url_text).ok()?;
                let addr: IpAddr = url.host_str()?.parse().ok()?;
                let port: u16 = url.port_or_known_default()?;
                return Some((SocketAddr::new(addr, port), url.path().to_string()));
            }
        }
    }
    None
}

pub fn parse_get_external_ip_response(text: String) -> Option<IpAddr> {
    let mut xml = xmltree::Element::parse(text.as_bytes()).ok()?;
    let body = xml.get_mut_child("Body")?;
    let ok = body.take_child("GetExternalIPAddressResponse")?;
    ok.get_child("NewExternalIPAddress")
        .and_then(|e| e.get_text())
        .and_then(|t| t.parse::<IpAddr>().ok())
}
