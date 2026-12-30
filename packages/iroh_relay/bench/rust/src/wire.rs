//! iroh-relay 1.3.0 wire code (`protos/common.rs`, `protos/relay.rs`,
//! `key_cache.rs`, and the UDP way of `protos/udp.rs`), copied from the
//! crate because these functions are `pub(crate)` there. Only error types
//! are simplified (`n0_error` stack errors become a plain enum).

use std::num::{NonZeroU16, NonZeroUsize};
use std::sync::{Arc, Mutex};

use bytes::{Buf, BufMut, Bytes, BytesMut};
use iroh_base::{EndpointId, PublicKey};
use noq_proto::{
    coding::{Decodable, Encodable},
    VarInt,
};

pub const MAX_PACKET_SIZE: usize = 64 * 1024;

#[repr(u32)]
#[derive(Copy, Clone, PartialEq, Eq, Debug)]
pub enum FrameType {
    ServerChallenge = 0,
    ClientAuth = 1,
    ServerConfirmsAuth = 2,
    ServerDeniesAuth = 3,
    ClientToRelayDatagram = 4,
    ClientToRelayDatagramBatch = 5,
    RelayToClientDatagram = 6,
    RelayToClientDatagramBatch = 7,
    EndpointGone = 8,
    Ping = 9,
    Pong = 10,
    Health = 11,
    Restarting = 12,
    Status = 13,
}

impl FrameType {
    fn from_repr(x: u32) -> Option<Self> {
        use FrameType::*;
        Some(match x {
            0 => ServerChallenge,
            1 => ClientAuth,
            2 => ServerConfirmsAuth,
            3 => ServerDeniesAuth,
            4 => ClientToRelayDatagram,
            5 => ClientToRelayDatagramBatch,
            6 => RelayToClientDatagram,
            7 => RelayToClientDatagramBatch,
            8 => EndpointGone,
            9 => Ping,
            10 => Pong,
            11 => Health,
            12 => Restarting,
            13 => Status,
            _ => return None,
        })
    }

    pub fn write_to<O: BufMut>(&self, mut dst: O) -> O {
        VarInt::from(*self as u32).encode(&mut dst);
        dst
    }

    pub fn from_bytes(buf: &mut impl Buf) -> Result<Self, Error> {
        let tag = VarInt::decode(buf).map_err(|_| Error::UnexpectedEnd)?;
        let tag_u32 = u32::try_from(u64::from(tag)).map_err(|_| Error::UnknownFrameType)?;
        FrameType::from_repr(tag_u32).ok_or(Error::UnknownFrameType)
    }
}

#[derive(Debug)]
pub enum Error {
    UnexpectedEnd,
    UnknownFrameType,
    FrameTooLarge,
    InvalidPublicKey,
    InvalidFrame,
    InvalidFrameType,
    InvalidProtocolMessageEncoding,
    FrameNotAllowedInVersion,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProtocolVersion {
    V1,
    V2,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Status {
    Healthy,
    SameEndpointIdConnected,
    RateLimited,
    Unknown(u8),
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Datagrams {
    pub ecn: Option<noq_proto::EcnCodepoint>,
    pub segment_size: Option<NonZeroU16>,
    pub contents: Bytes,
}

impl Datagrams {
    fn write_to<O: BufMut>(&self, mut dst: O) -> O {
        let ecn = self.ecn.map_or(0, |ecn| ecn as u8);
        dst.put_u8(ecn);
        if let Some(segment_size) = self.segment_size {
            dst.put_u16(segment_size.into());
        }
        dst.put(self.contents.as_ref());
        dst
    }

    fn encoded_len(&self) -> usize {
        1 + self.segment_size.map_or(0, |_| 2) + self.contents.len()
    }

    #[allow(clippy::len_zero)]
    fn from_bytes(mut bytes: Bytes, is_batch: bool) -> Result<Self, Error> {
        if is_batch {
            if bytes.len() < 3 {
                return Err(Error::InvalidFrame);
            }
        } else if bytes.len() < 1 {
            return Err(Error::InvalidFrame);
        }
        let ecn_byte = bytes.get_u8();
        let ecn = noq_proto::EcnCodepoint::from_bits(ecn_byte);
        let segment_size = if is_batch {
            let segment_size = bytes.get_u16();
            NonZeroU16::new(segment_size)
        } else {
            None
        };
        Ok(Self {
            ecn,
            segment_size,
            contents: bytes,
        })
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum RelayToClientMsg {
    Datagrams {
        remote_endpoint_id: EndpointId,
        datagrams: Datagrams,
    },
    EndpointGone(EndpointId),
    Status(Status),
    Restarting { reconnect_in: u32, try_for: u32 },
    Ping([u8; 8]),
    Pong([u8; 8]),
    Health { problem: String },
}

impl RelayToClientMsg {
    pub fn typ(&self) -> FrameType {
        match self {
            Self::Datagrams { datagrams, .. } => {
                if datagrams.segment_size.is_some() {
                    FrameType::RelayToClientDatagramBatch
                } else {
                    FrameType::RelayToClientDatagram
                }
            }
            Self::EndpointGone { .. } => FrameType::EndpointGone,
            Self::Ping { .. } => FrameType::Ping,
            Self::Pong { .. } => FrameType::Pong,
            Self::Status { .. } => FrameType::Status,
            Self::Restarting { .. } => FrameType::Restarting,
            Self::Health { .. } => FrameType::Health,
        }
    }

    pub fn write_to<O: BufMut>(&self, mut dst: O) -> O {
        dst = self.typ().write_to(dst);
        match self {
            Self::Datagrams {
                remote_endpoint_id,
                datagrams,
            } => {
                dst.put(remote_endpoint_id.as_ref());
                dst = datagrams.write_to(dst);
            }
            Self::EndpointGone(endpoint_id) => {
                dst.put(endpoint_id.as_ref());
            }
            Self::Ping(data) => {
                dst.put(&data[..]);
            }
            Self::Pong(data) => {
                dst.put(&data[..]);
            }
            Self::Health { problem } => {
                dst.put(problem.as_ref());
            }
            Self::Restarting {
                reconnect_in,
                try_for,
            } => {
                dst.put_u32(*reconnect_in);
                dst.put_u32(*try_for);
            }
            Self::Status(status) => {
                dst.put_u8(match status {
                    Status::Healthy => 0,
                    Status::SameEndpointIdConnected => 1,
                    Status::RateLimited => 2,
                    Status::Unknown(d) => *d,
                });
            }
        }
        dst
    }

    pub fn encoded_len(&self) -> usize {
        let payload_len = match self {
            Self::Datagrams { datagrams, .. } => 32 + datagrams.encoded_len(),
            Self::EndpointGone(_) => 32,
            Self::Ping(_) | Self::Pong(_) => 8,
            Self::Status(_) => 1,
            Self::Restarting { .. } => 8,
            Self::Health { problem } => problem.len(),
        };
        1 + payload_len
    }

    pub fn from_bytes(
        mut content: Bytes,
        cache: &KeyCache,
        protocol_version: ProtocolVersion,
    ) -> Result<Self, Error> {
        let frame_type = FrameType::from_bytes(&mut content)?;
        let frame_len = content.len();
        if frame_len > MAX_PACKET_SIZE {
            return Err(Error::FrameTooLarge);
        }
        let res = match frame_type {
            FrameType::RelayToClientDatagram | FrameType::RelayToClientDatagramBatch => {
                if content.len() < EndpointId::LENGTH {
                    return Err(Error::InvalidFrame);
                }
                let remote_endpoint_id = cache.key_from_slice(&content[..EndpointId::LENGTH])?;
                let datagrams = Datagrams::from_bytes(
                    content.slice(EndpointId::LENGTH..),
                    frame_type == FrameType::RelayToClientDatagramBatch,
                )?;
                Self::Datagrams {
                    remote_endpoint_id,
                    datagrams,
                }
            }
            FrameType::EndpointGone => {
                if content.len() != EndpointId::LENGTH {
                    return Err(Error::InvalidFrame);
                }
                Self::EndpointGone(cache.key_from_slice(content.as_ref())?)
            }
            FrameType::Ping => {
                if content.len() != 8 {
                    return Err(Error::InvalidFrame);
                }
                let mut data = [0u8; 8];
                data.copy_from_slice(&content[..8]);
                Self::Ping(data)
            }
            FrameType::Pong => {
                if content.len() != 8 {
                    return Err(Error::InvalidFrame);
                }
                let mut data = [0u8; 8];
                data.copy_from_slice(&content[..8]);
                Self::Pong(data)
            }
            FrameType::Health => {
                if protocol_version != ProtocolVersion::V1 {
                    return Err(Error::FrameNotAllowedInVersion);
                }
                let problem = std::str::from_utf8(&content)
                    .map_err(|_| Error::InvalidProtocolMessageEncoding)?
                    .to_owned();
                Self::Health { problem }
            }
            FrameType::Restarting => {
                if content.len() != 8 {
                    return Err(Error::InvalidFrame);
                }
                let reconnect_in = u32::from_be_bytes(content[..4].try_into().unwrap());
                let try_for = u32::from_be_bytes(content[4..].try_into().unwrap());
                Self::Restarting {
                    reconnect_in,
                    try_for,
                }
            }
            FrameType::Status => {
                if protocol_version != ProtocolVersion::V2 {
                    return Err(Error::FrameNotAllowedInVersion);
                }
                if content.is_empty() {
                    return Err(Error::InvalidFrame);
                }
                Self::Status(match content.get_u8() {
                    0 => Status::Healthy,
                    1 => Status::SameEndpointIdConnected,
                    2 => Status::RateLimited,
                    n => Status::Unknown(n),
                })
            }
            _ => return Err(Error::InvalidFrameType),
        };
        Ok(res)
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ClientToRelayMsg {
    Ping([u8; 8]),
    Pong([u8; 8]),
    Datagrams {
        dst_endpoint_id: EndpointId,
        datagrams: Datagrams,
    },
}

impl ClientToRelayMsg {
    pub fn typ(&self) -> FrameType {
        match self {
            Self::Datagrams { datagrams, .. } => {
                if datagrams.segment_size.is_some() {
                    FrameType::ClientToRelayDatagramBatch
                } else {
                    FrameType::ClientToRelayDatagram
                }
            }
            Self::Ping { .. } => FrameType::Ping,
            Self::Pong { .. } => FrameType::Pong,
        }
    }

    pub fn to_bytes(&self) -> BytesMut {
        self.write_to(BytesMut::with_capacity(self.encoded_len()))
    }

    pub fn write_to<O: BufMut>(&self, mut dst: O) -> O {
        dst = self.typ().write_to(dst);
        match self {
            Self::Datagrams {
                dst_endpoint_id,
                datagrams,
            } => {
                dst.put(dst_endpoint_id.as_ref());
                dst = datagrams.write_to(dst);
            }
            Self::Ping(data) => {
                dst.put(&data[..]);
            }
            Self::Pong(data) => {
                dst.put(&data[..]);
            }
        }
        dst
    }

    pub fn encoded_len(&self) -> usize {
        let payload_len = match self {
            Self::Ping(_) | Self::Pong(_) => 8,
            Self::Datagrams { datagrams, .. } => 32 + datagrams.encoded_len(),
        };
        1 + payload_len
    }

    pub fn from_bytes(mut content: Bytes, cache: &KeyCache) -> Result<Self, Error> {
        let frame_type = FrameType::from_bytes(&mut content)?;
        let frame_len = content.len();
        if frame_len > MAX_PACKET_SIZE {
            return Err(Error::FrameTooLarge);
        }
        let res = match frame_type {
            FrameType::ClientToRelayDatagram | FrameType::ClientToRelayDatagramBatch => {
                if content.len() < EndpointId::LENGTH {
                    return Err(Error::InvalidFrame);
                }
                let dst_endpoint_id = cache.key_from_slice(&content[..EndpointId::LENGTH])?;
                let datagrams = Datagrams::from_bytes(
                    content.slice(EndpointId::LENGTH..),
                    frame_type == FrameType::ClientToRelayDatagramBatch,
                )?;
                Self::Datagrams {
                    dst_endpoint_id,
                    datagrams,
                }
            }
            FrameType::Ping => {
                if content.len() != 8 {
                    return Err(Error::InvalidFrame);
                }
                let mut data = [0u8; 8];
                data.copy_from_slice(&content[..8]);
                Self::Ping(data)
            }
            FrameType::Pong => {
                if content.len() != 8 {
                    return Err(Error::InvalidFrame);
                }
                let mut data = [0u8; 8];
                data.copy_from_slice(&content[..8]);
                Self::Pong(data)
            }
            _ => return Err(Error::InvalidFrameType),
        };
        Ok(res)
    }
}

/// `key_cache.rs`.
#[derive(Debug, Clone)]
pub struct KeyCache(Inner);

#[derive(Debug, Clone)]
enum Inner {
    Disabled,
    Shared(Arc<Mutex<lru::LruCache<PublicKey, ()>>>),
}

impl KeyCache {
    pub fn new(capacity: usize) -> Self {
        match NonZeroUsize::new(capacity) {
            None => Self(Inner::Disabled),
            Some(capacity) => Self(Inner::Shared(Arc::new(Mutex::new(lru::LruCache::new(
                capacity,
            ))))),
        }
    }

    pub fn key_from_slice(&self, slice: &[u8]) -> Result<PublicKey, Error> {
        let Inner::Shared(cache) = &self.0 else {
            return PublicKey::try_from(slice).map_err(|_| Error::InvalidPublicKey);
        };
        let Ok(bytes) = <[u8; 32]>::try_from(slice) else {
            return Err(Error::InvalidPublicKey);
        };
        let mut cache = cache.lock().expect("not poisoned");
        if let Some((key, _)) = cache.get_key_value(&bytes) {
            return Ok(*key);
        }
        let key = PublicKey::from_bytes(&bytes).map_err(|_| Error::InvalidPublicKey)?;
        cache.put(key, ());
        Ok(key)
    }
}

// protos/udp.rs (the UDP way of the 1.3.0 tree this package tracks).
pub const MAGIC: [u8; 4] = *b"irU1";
pub const TOKEN_LEN: usize = 16;
pub const HELLO: u8 = 1;
pub const DATA: u8 = 3;
pub type Token = [u8; TOKEN_LEN];

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Packet {
    Hello { token: Token, flags: u8 },
    HelloAck,
    ToRelay { token: Token, dst: [u8; 32], ecn: u8, contents: Bytes },
    FromRelay { src: [u8; 32], ecn: u8, contents: Bytes },
}

pub fn read_to_relay(packet: &Bytes) -> Option<Packet> {
    let (kind, rest) = head(packet)?;
    let token: Token = rest.get(..TOKEN_LEN)?.try_into().ok()?;
    let rest = &rest[TOKEN_LEN..];
    match kind {
        HELLO => Some(Packet::Hello {
            token,
            flags: *rest.first()?,
        }),
        DATA => {
            let dst: [u8; 32] = rest.get(..32)?.try_into().ok()?;
            let ecn = *rest.get(32)?;
            let start = 4 + 1 + TOKEN_LEN + 33;
            if packet.len() <= start {
                return None;
            }
            Some(Packet::ToRelay {
                token,
                dst,
                ecn,
                contents: packet.slice(start..),
            })
        }
        _ => None,
    }
}

fn head(packet: &[u8]) -> Option<(u8, &[u8])> {
    if packet.get(..4)? != MAGIC {
        return None;
    }
    Some((*packet.get(4)?, &packet[5..]))
}

pub fn to_relay(out: &mut BytesMut, token: &Token, dst: &EndpointId, ecn: u8, datagram: &[u8]) {
    out.clear();
    out.reserve(4 + 1 + TOKEN_LEN + 33 + datagram.len());
    out.put_slice(&MAGIC);
    out.put_u8(DATA);
    out.put_slice(token);
    out.put_slice(dst.as_bytes());
    out.put_u8(ecn);
    out.put_slice(datagram);
}

pub fn from_relay(out: &mut BytesMut, src: &EndpointId, ecn: u8, datagram: &[u8]) {
    out.clear();
    out.reserve(4 + 1 + 33 + datagram.len());
    out.put_slice(&MAGIC);
    out.put_u8(DATA);
    out.put_slice(src.as_bytes());
    out.put_u8(ecn);
    out.put_slice(datagram);
}
