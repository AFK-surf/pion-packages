// The workloads of ../../pion/src/main.pion on sctp-proto.
use bytes::Bytes;
use sctp_proto::{
    Association, AssociationHandle, ClientConfig, DatagramEvent, Endpoint, EndpointConfig, Event, Payload,
    PayloadProtocolIdentifier, ServerConfig, StreamEvent, TransportConfig,
};
use std::collections::VecDeque;
use std::net::SocketAddr;
use std::sync::Arc;
use std::time::{Duration, Instant};

fn message(size: usize, seed: u32) -> Bytes {
    let mut x = seed;
    (0..size)
        .map(|_| {
            x = x.wrapping_mul(1664525).wrapping_add(1013904223);
            (x >> 24) as u8
        })
        .collect::<Vec<u8>>()
        .into()
}

struct End {
    endpoint: Endpoint,
    association: Option<(AssociationHandle, Association)>,
    inbox: VecDeque<(Instant, Bytes)>,
    peer: SocketAddr,
    sent: usize,
}

impl End {
    fn flush(&mut self, to: &mut End, now: Instant, drop: usize) {
        let mut out = Vec::new();
        while let Some(t) = self.endpoint.poll_transmit() {
            out.push(t);
        }
        if let Some((_, a)) = &mut self.association {
            while let Some(t) = a.poll_transmit(now) {
                out.push(t);
            }
        }
        for t in out {
            if let Payload::RawEncode(packets) = t.payload {
                for p in packets {
                    self.sent += 1;
                    if drop == 0 || self.sent % drop != 0 {
                        to.inbox.push_back((now + Duration::from_millis(10), p));
                    }
                }
            }
        }
    }

    fn take(&mut self, now: Instant) -> bool {
        let mut any = false;
        while self.inbox.front().is_some_and(|x| x.0 <= now) {
            let (_, p) = self.inbox.pop_front().unwrap();
            any = true;
            match self.endpoint.handle(now, self.peer, None, None, p) {
                Some((h, DatagramEvent::NewAssociation(a))) => self.association = Some((h, a)),
                Some((_, DatagramEvent::AssociationEvent(e))) => self.association.as_mut().unwrap().1.handle_event(e),
                None => {}
            }
        }
        any
    }

    fn timeout(&self) -> Option<Instant> {
        self.association.as_ref().and_then(|a| a.1.poll_timeout())
    }
}

fn config() -> TransportConfig {
    TransportConfig::default().with_max_receive_buffer_size(4194304)
}

fn transfer(count: usize, size: usize, drop: usize, limit: usize) -> String {
    // The packets of the Pion side: 1191 bytes, 12 of header and 16 of DATA header.
    let mut endpoint = EndpointConfig::new();
    endpoint.max_payload_size(1160);
    let endpoint = Arc::new(endpoint);
    let mut server = ServerConfig::new();
    server.transport = Arc::new(config());
    let mut client = ClientConfig::new();
    client.transport = Arc::new(config());
    let (l, r): (SocketAddr, SocketAddr) = ("192.0.2.1:5000".parse().unwrap(), "192.0.2.2:5000".parse().unwrap());
    let end = |e, peer| End { endpoint: e, association: None, inbox: VecDeque::new(), peer, sent: 0 };
    let mut left = end(Endpoint::new(endpoint.clone(), None), r);
    let mut right = end(Endpoint::new(endpoint, Some(Arc::new(server))), l);
    let bodies: Vec<Bytes> = (0..16).map(|i| message(size, i + 1)).collect();
    let mut now = Instant::now();
    left.association = Some(left.endpoint.connect(now, client, r).unwrap());
    let (mut queued, mut got, mut bytes, mut sum) = (0, 0, 0u64, 0u32);
    let mut up = false;
    let mut buffer = vec![0u8; size];
    while got < count {
        if up {
            let mut stream = left.association.as_mut().unwrap().1.stream(0).unwrap();
            while queued < count && stream.buffered_amount().unwrap() < limit {
                stream.write_sctp(&bodies[queued & 15], PayloadProtocolIdentifier::Binary).unwrap();
                queued += 1;
            }
        }
        left.flush(&mut right, now, drop);
        right.flush(&mut left, now, 0);
        let mut moved = right.take(now);
        moved |= left.take(now);
        if let Some((_, a)) = &mut right.association {
            while let Some(e) = a.poll() {
                if let Event::Stream(StreamEvent::Opened { .. }) = e {
                    while a.accept_stream().is_some() {}
                }
            }
            if let Ok(mut stream) = a.stream(0) {
                while let Ok(Some(chunks)) = stream.read_sctp() {
                    let n = chunks.read(&mut buffer).unwrap();
                    assert!(buffer[..n] == bodies[got & 15][..], "corrupt message");
                    sum = sum.wrapping_mul(31).wrapping_add(u32::from_be_bytes(buffer[n - 4..n].try_into().unwrap()));
                    bytes += n as u64;
                    got += 1;
                }
            }
        }
        if let Some((_, a)) = &mut left.association {
            while let Some(e) = a.poll() {
                if let Event::Connected = e {
                    a.open_stream(0, PayloadProtocolIdentifier::Binary).unwrap();
                    up = true;
                    moved = true;
                }
            }
        }
        if moved {
            continue;
        }
        let next = [left.timeout(), right.timeout(), left.inbox.front().map(|x| x.0), right.inbox.front().map(|x| x.0)];
        now = now.max(next.into_iter().flatten().min().unwrap());
        for end in [&mut left, &mut right] {
            if let Some((_, a)) = &mut end.association {
                a.handle_timeout(now);
            }
        }
    }
    format!("messages={got} bytes={bytes} sum={sum}")
}

fn checksums() -> String {
    // As in sctp-proto's util.rs.
    const CRC: crc::Crc<u32, crc::Table<16>> = crc::Crc::<u32, crc::Table<16>>::new(&crc::CRC_32_ISCSI);
    let packets: Vec<Bytes> = (0..64).map(|i| message(1200, i + 1)).collect();
    let mut sum = 0u32;
    for i in 0..2000000 {
        sum = sum.wrapping_mul(31).wrapping_add(CRC.checksum(&packets[i & 63]));
    }
    format!("packets=2000000 bytes=2400000000 sum={sum}")
}

fn main() {
    let mode = std::env::args().nth(1).unwrap_or_default();
    println!(
        "{}",
        match mode.as_str() {
            "crc" => checksums(),
            "bulk" => transfer(16000, 65536, 0, 1048576),
            "small" => transfer(3000000, 100, 0, 65536),
            "lossy" => transfer(4000, 65536, 50, 1048576),
            _ => panic!("usage: crc|bulk|small|lossy"),
        }
    );
}
