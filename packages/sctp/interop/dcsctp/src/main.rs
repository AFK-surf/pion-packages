//! Interoperability of packages/sctp with another SCTP implementation, on a virtual clock and a link that loses packets
//! by a fixed pseudorandom sequence. Usage: `sctp-interop <pion end> [<foreign end>]`. Without the second program the
//! foreign end is dcSCTP in this process; with it, a program that speaks the line protocol of `../usrsctp/peer.c`.
//! DCEP on the foreign side is written out here byte by byte, as browsers send it.
use bytes::Bytes;
use dcsctp::api::{DcSctpSocket, Message, Options, PpId, SendOptions, Socket, SocketEvent, SocketTime, StreamId};
use std::collections::BTreeMap;
use std::io::{BufRead, BufReader, Write};
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};
use std::time::Duration;

#[derive(Debug, PartialEq)]
enum Out {
    Tx(Vec<u8>),
    Connected,
    Message(u16, u32, Vec<u8>),
    IncomingReset(u16),
    ResetDone(u16),
    Closed,
    Failed(String),
}

trait Foreign {
    fn connect(&mut self, now: i64);
    fn packet(&mut self, now: i64, data: &[u8]);
    fn time(&mut self, now: i64);
    fn send(&mut self, now: i64, stream: u16, ppid: u32, data: &[u8], unordered: bool, retransmits: Option<u16>);
    fn reset(&mut self, now: i64, stream: u16);
    fn shutdown(&mut self, now: i64);
    fn next(&self) -> Option<i64>;
    fn poll(&mut self) -> Vec<Out>;
}

struct DcSctp(Socket);

impl DcSctp {
    fn new(interleaving: bool) -> Self {
        let options = Options { enable_message_interleaving: interleaving, ..Options::default() };
        DcSctp(Socket::new("foreign", &options))
    }
    fn at(&mut self, now: i64) {
        self.0.advance_time(SocketTime::zero() + Duration::from_millis(now as u64));
    }
}

impl Foreign for DcSctp {
    fn connect(&mut self, now: i64) {
        self.at(now);
        self.0.connect();
    }
    fn packet(&mut self, now: i64, data: &[u8]) {
        self.at(now);
        self.0.handle_input(Bytes::copy_from_slice(data));
    }
    fn time(&mut self, now: i64) {
        self.at(now);
    }
    fn send(&mut self, now: i64, stream: u16, ppid: u32, data: &[u8], unordered: bool, retransmits: Option<u16>) {
        self.at(now);
        let options = SendOptions { unordered, max_retransmissions: retransmits, ..SendOptions::default() };
        self.0.send(Message::new(StreamId(stream), PpId(ppid), Bytes::copy_from_slice(data)), &options).expect("send");
    }
    fn reset(&mut self, now: i64, stream: u16) {
        self.at(now);
        self.0.reset_streams(&[StreamId(stream)]).expect("reset");
    }
    fn shutdown(&mut self, now: i64) {
        self.at(now);
        self.0.shutdown();
    }
    fn next(&self) -> Option<i64> {
        let t = self.0.poll_timeout();
        if t == SocketTime::infinite_future() {
            return None;
        }
        // Round up: a timer never runs early.
        Some((t - SocketTime::zero()).as_nanos().div_ceil(1_000_000) as i64)
    }
    fn poll(&mut self) -> Vec<Out> {
        let mut out = Vec::new();
        while let Some(e) = self.0.poll_event() {
            match e {
                SocketEvent::SendPacket(p) => out.push(Out::Tx(p.to_vec())),
                SocketEvent::OnConnected() => out.push(Out::Connected),
                SocketEvent::OnClosed() => out.push(Out::Closed),
                SocketEvent::OnConnectionRestarted() => out.push(Out::Failed("restarted".into())),
                SocketEvent::OnAborted(kind, why) => out.push(Out::Failed(format!("aborted {kind:?} {why}"))),
                SocketEvent::OnError(kind, why) => out.push(Out::Failed(format!("error {kind:?} {why}"))),
                SocketEvent::OnStreamsResetFailed(ids) => out.push(Out::Failed(format!("reset failed {ids:?}"))),
                SocketEvent::OnStreamsResetPerformed(ids) => out.extend(ids.iter().map(|s| Out::ResetDone(s.0))),
                SocketEvent::OnIncomingStreamReset(ids) => out.extend(ids.iter().map(|s| Out::IncomingReset(s.0))),
                _ => {}
            }
        }
        while let Some(m) = self.0.get_next_message() {
            out.push(Out::Message(m.stream_id.0, m.ppid.0, m.payload.to_vec()));
        }
        out
    }
}

fn hex(data: &[u8]) -> String {
    data.iter().map(|b| format!("{b:02x}")).collect()
}

fn unhex(s: &str) -> Vec<u8> {
    (0..s.len() / 2).map(|i| u8::from_str_radix(&s[2 * i..2 * i + 2], 16).unwrap()).collect()
}

/// A child process that answers every line with lines up to `next <now>`.
struct Lines {
    child: Child,
    input: ChildStdin,
    output: BufReader<ChildStdout>,
    next: i64,
}

impl Lines {
    fn new(program: &str, client: bool, interleaving: bool) -> Self {
        let mut child = Command::new(program).stdin(Stdio::piped()).stdout(Stdio::piped()).spawn().expect(program);
        let mut input = child.stdin.take().unwrap();
        let output = BufReader::new(child.stdout.take().unwrap());
        writeln!(input, "new {} {}", client as u8, interleaving as u8).unwrap();
        Lines { child, input, output, next: -1 }
    }
    fn ask(&mut self, line: &str) -> Vec<String> {
        writeln!(self.input, "{line}").unwrap();
        let mut out = Vec::new();
        loop {
            let mut answer = String::new();
            assert!(self.output.read_line(&mut answer).unwrap() > 0, "the program ended");
            let answer = answer.trim_end();
            if let Some(next) = answer.strip_prefix("next ") {
                self.next = next.parse().unwrap();
                return out;
            }
            out.push(answer.to_string());
        }
    }
    fn next(&self) -> Option<i64> {
        (self.next >= 0).then_some(self.next)
    }
}

impl Drop for Lines {
    fn drop(&mut self) {
        let _ = self.child.kill();
        let _ = self.child.wait();
    }
}

struct Program {
    lines: Lines,
    pending: Vec<Out>,
}

impl Program {
    fn ask(&mut self, line: &str) {
        for answer in self.lines.ask(line) {
            let f: Vec<&str> = answer.split(' ').collect();
            self.pending.push(match f[0] {
                "tx" => Out::Tx(unhex(f[1])),
                "connected" => Out::Connected,
                "message" => Out::Message(f[1].parse().unwrap(), f[2].parse().unwrap(), unhex(&f[3][1..])),
                "incoming-reset" => Out::IncomingReset(f[1].parse().unwrap()),
                "reset-done" => Out::ResetDone(f[1].parse().unwrap()),
                "closed" => Out::Closed,
                _ => Out::Failed(answer.clone()),
            });
        }
    }
}

impl Foreign for Program {
    fn connect(&mut self, now: i64) {
        self.ask(&format!("connect {now}"));
    }
    fn packet(&mut self, now: i64, data: &[u8]) {
        self.ask(&format!("packet {now} {}", hex(data)));
    }
    fn time(&mut self, now: i64) {
        self.ask(&format!("time {now}"));
    }
    fn send(&mut self, now: i64, stream: u16, ppid: u32, data: &[u8], unordered: bool, retransmits: Option<u16>) {
        let retransmits = retransmits.map_or(-1, i32::from);
        self.ask(&format!("send {now} {stream} {ppid} {} {retransmits} x{}", unordered as u8, hex(data)));
    }
    fn reset(&mut self, now: i64, stream: u16) {
        self.ask(&format!("reset {now} {stream}"));
    }
    fn shutdown(&mut self, now: i64) {
        self.ask(&format!("shutdown {now}"));
    }
    fn next(&self) -> Option<i64> {
        self.lines.next()
    }
    fn poll(&mut self) -> Vec<Out> {
        std::mem::take(&mut self.pending)
    }
}

const DELAY: i64 = 20;

struct Net {
    pion: Lines,
    foreign: Box<dyn Foreign>,
    now: i64,
    /// Percent of packets lost.
    loss: u32,
    random: u32,
    serial: u64,
    /// Packets under way by arrival; `true` towards Pion.
    link: BTreeMap<(i64, u64), (bool, Vec<u8>)>,
    packets: usize,
    from_pion: Vec<String>,
    from_foreign: Vec<Out>,
}

impl Net {
    fn carry(&mut self, to_pion: bool, data: Vec<u8>) {
        self.packets += 1;
        self.serial += 1;
        self.random = self.random.wrapping_mul(1664525).wrapping_add(1013904223);
        if (self.random >> 16) % 100 >= self.loss {
            self.link.insert((self.now + DELAY, self.serial), (to_pion, data));
        }
    }
    fn pion(&mut self, line: &str) -> Option<String> {
        let mut answer = None;
        for l in self.pion.ask(line) {
            if let Some(packet) = l.strip_prefix("tx ") {
                self.carry(false, unhex(packet));
            } else if let Some(id) = l.strip_prefix("id ") {
                answer = Some(id.to_string());
            } else if !l.starts_with("low ") {
                assert!(!l.starts_with("error"), "{line:.60}: {l}");
                self.from_pion.push(l);
            }
        }
        answer
    }
    fn foreign(&mut self, act: impl FnOnce(&mut dyn Foreign, i64)) {
        act(self.foreign.as_mut(), self.now);
        for out in self.foreign.poll() {
            match out {
                Out::Tx(p) => self.carry(true, p),
                Out::Failed(why) => panic!("foreign end at {}: {why}", self.now),
                other => self.from_foreign.push(other),
            }
        }
    }
    /// Run until `done` or for a virtual minute.
    fn run(&mut self, what: &str, mut done: impl FnMut(&Net) -> bool) {
        let end = self.now + 60_000;
        while !done(self) {
            let arrival = self.link.keys().next().map(|k| k.0);
            let next = [arrival, self.pion.next(), self.foreign.next()].into_iter().flatten().min();
            let next = next.filter(|t| *t <= end);
            let Some(next) = next else {
                panic!("{what}: nothing happens after {}: {:.300?} {:.300?}", self.now, self.from_pion, self.from_foreign)
            };
            self.now = self.now.max(next);
            if arrival.is_some_and(|t| t <= self.now) {
                let (_, (to_pion, data)) = self.link.pop_first().unwrap();
                if to_pion {
                    let line = format!("packet {} {}", self.now, hex(&data));
                    self.pion(&line);
                } else {
                    self.foreign(|f, now| f.packet(now, &data));
                }
                continue;
            }
            if self.pion.next().is_some_and(|t| t <= self.now) {
                let line = format!("time {}", self.now);
                self.pion(&line);
            }
            if self.foreign.next().is_some_and(|t| t <= self.now) {
                self.foreign(|f, now| f.time(now));
            }
        }
    }
    fn pion_says(&mut self, line: &str) {
        self.run(line, |n| n.from_pion.iter().any(|l| l == line));
        let at = self.from_pion.iter().position(|l| l == line).unwrap();
        self.from_pion.remove(at);
    }
    fn foreign_says(&mut self, out: Out) {
        self.run(&format!("{out:.200?}"), |n| n.from_foreign.contains(&out));
        let at = self.from_foreign.iter().position(|o| *o == out).unwrap();
        self.from_foreign.remove(at);
    }
}

fn body(size: usize, seed: u32) -> Vec<u8> {
    let mut x = seed;
    (0..size)
        .map(|_| {
            x = x.wrapping_mul(1664525).wrapping_add(1013904223);
            (x >> 24) as u8
        })
        .collect()
}

/// DATA_CHANNEL_OPEN (RFC 8832 section 5.1), priority 256.
fn dcep_open(kind: u8, reliability: u32, label: &str) -> Vec<u8> {
    let mut m = vec![3, kind, 1, 0];
    m.extend(reliability.to_be_bytes());
    m.extend((label.len() as u16).to_be_bytes());
    m.extend([0, 0]);
    m.extend(label.as_bytes());
    m
}

#[derive(Clone, Copy, Debug)]
enum First {
    Pion,
    Foreign,
    Both,
}

fn scenario(pion: &str, foreign: Option<&str>, first: First, interleaving: bool, loss: u32) -> String {
    let pion_client = !matches!(first, First::Foreign);
    let mut n = Net {
        pion: Lines::new(pion, pion_client, interleaving),
        foreign: match foreign {
            None => Box::new(DcSctp::new(interleaving)),
            Some(p) => Box::new(Program { lines: Lines::new(p, !pion_client, interleaving), pending: vec![] }),
        },
        now: 0,
        loss,
        random: 7 + loss,
        serial: 0,
        link: BTreeMap::new(),
        packets: 0,
        from_pion: vec![],
        from_foreign: vec![],
    };

    // A channel opened before the association exists.
    let ours: u16 = n.pion("open 0 chat 1 -1 -1").unwrap().parse().unwrap();
    assert_eq!(ours, !pion_client as u16);
    if !matches!(first, First::Foreign) {
        n.pion("connect 0");
    }
    if !matches!(first, First::Pion) {
        n.foreign(|f, now| f.connect(now));
    }
    n.pion_says("connected");
    n.foreign_says(Out::Connected);

    // Pion opens, the other side acknowledges.
    n.foreign_says(Out::Message(ours, 50, dcep_open(0, 0, "chat")));
    n.foreign(|f, now| f.send(now, ours, 50, &[2], false, None));
    n.pion_says(&format!("opened {ours} chat true -1 -1 false"));

    // The other side opens, unordered and without retransmission; Pion acknowledges.
    let theirs = ours ^ 1;
    n.foreign(|f, now| f.send(now, theirs, 50, &dcep_open(0x81, 0, "fast"), false, None));
    n.pion_says(&format!("opened {theirs} fast false 0 -1 true"));
    n.foreign_says(Out::Message(theirs, 50, vec![2]));

    // Reliable and ordered both ways, up to the 256 KiB browsers accept. An empty message is one zero byte.
    let sizes = [0, 1, 3, 1200, 65536, 262144, 0, 17];
    for (i, size) in sizes.into_iter().enumerate() {
        let (text, data) = (i % 2 == 0, body(size, i as u32));
        let line = format!("send {} {ours} {} x{}", n.now, text as u8, hex(&data));
        n.pion(&line);
        let ppid = if size > 0 { if text { 51 } else { 53 } } else if text { 56 } else { 57 };
        let wire = if size > 0 { data } else { vec![0] };
        n.foreign(|f, now| f.send(now, ours, ppid, &wire, false, None));
    }
    let wanted: Vec<String> = sizes.iter().enumerate()
        .map(|(i, size)| format!("message {ours} {} x{}", i % 2 == 0, hex(&body(*size, i as u32)))).collect();
    n.run("ordered messages to Pion", |n| n.from_pion.len() == sizes.len());
    assert!(n.from_pion == wanted, "order or contents to Pion");
    n.run("ordered messages from Pion", |n| n.from_foreign.len() == sizes.len());
    for (i, (size, out)) in sizes.into_iter().zip(&n.from_foreign).enumerate() {
        let Out::Message(stream, ppid, data) = out else { panic!("{out:.100?}") };
        assert_eq!((*stream, *ppid), (ours, [if size > 0 { 51 } else { 56 }, if size > 0 { 53 } else { 57 }][i % 2]));
        // What an empty message carries is ignored (RFC 8831 section 6.6).
        assert!(if size > 0 { *data == body(size, i as u32) } else { data.len() == 1 }, "contents from Pion");
    }
    n.from_pion.clear();
    n.from_foreign.clear();

    // Partial reliability: lost messages are given up (FORWARD-TSN), the rest arrives whole and once.
    const COUNT: usize = 200;
    for i in 0..COUNT {
        let data = body(3000, 1000 + i as u32);
        let line = format!("send {} {theirs} 0 x{}", n.now, hex(&data));
        n.pion(&line);
        n.foreign(|f, now| f.send(now, theirs, 53, &data, true, Some(0)));
    }
    let line = format!("send {} {ours} 1 x656e64", n.now);
    n.pion(&line);
    n.foreign(|f, now| f.send(now, ours, 51, b"end", false, None));
    n.pion_says(&format!("message {ours} true x656e64"));
    n.foreign_says(Out::Message(ours, 51, b"end".to_vec()));
    // Let what was sent before the end finish.
    let until = n.now + 30_000;
    n.pion_idle(until);
    let known: Vec<String> = (0..COUNT).map(|i| hex(&body(3000, 1000 + i as u32))).collect();
    let mut to_pion: Vec<usize> = n.from_pion.iter()
        .map(|l| known.iter().position(|k| *l == format!("message {theirs} false x{k}")).expect("unknown message")).collect();
    let mut to_foreign: Vec<usize> = n.from_foreign.iter().map(|o| {
        let Out::Message(s, 53, data) = o else { panic!("{o:.100?}") };
        assert_eq!(*s, theirs);
        known.iter().position(|k| *k == hex(data)).expect("unknown message")
    }).collect();
    for got in [&mut to_pion, &mut to_foreign] {
        let count = got.len();
        got.sort();
        got.dedup();
        assert_eq!(count, got.len(), "a message arrived twice");
    }
    for count in [to_pion.len(), to_foreign.len()] {
        assert!(if loss == 0 { count == COUNT } else { count > COUNT / 2 && count < COUNT }, "{} and {} of {COUNT} arrived", to_pion.len(), to_foreign.len());
    }
    let partial = (to_pion.len(), to_foreign.len());
    n.from_pion.clear();
    n.from_foreign.clear();

    // Closing a channel resets its stream in both directions (RFC 6525, RFC 8831 section 6.7), from either side.
    let line = format!("close {} {ours}", n.now);
    n.pion(&line);
    n.foreign_says(Out::IncomingReset(ours));
    n.foreign(|f, now| f.reset(now, ours));
    n.pion_says(&format!("closed {ours}"));
    n.foreign_says(Out::ResetDone(ours));
    n.foreign(|f, now| f.reset(now, theirs));
    n.pion_says(&format!("closed {theirs}"));
    n.foreign_says(Out::ResetDone(theirs));
    n.foreign_says(Out::IncomingReset(theirs));

    // The IDs work again, with stream sequence numbers from zero.
    let line = format!("open {} again 1 -1 -1", n.now);
    assert_eq!(n.pion(&line).unwrap(), ours.to_string());
    n.foreign_says(Out::Message(ours, 50, dcep_open(0, 0, "again")));
    n.foreign(|f, now| f.send(now, ours, 50, &[2], false, None));
    n.pion_says(&format!("opened {ours} again true -1 -1 false"));
    n.foreign(|f, now| f.send(now, theirs, 50, &dcep_open(0, 0, "back"), false, None));
    n.pion_says(&format!("opened {theirs} back true -1 -1 true"));

    // An idle association is kept up by heartbeats.
    let until = n.now + 100_000;
    n.pion_idle(until);

    if matches!(first, First::Pion) {
        let line = format!("shutdown {}", n.now);
        n.pion(&line);
    } else {
        n.foreign(|f, now| f.shutdown(now));
    }
    n.pion_says("disconnected shutdown");
    n.foreign_says(Out::Closed);
    format!("ok first={first:?} interleaving={interleaving} loss={loss}% packets={} unreliable={}/{COUNT} to Pion, {}/{COUNT} from Pion",
        n.packets, partial.0, partial.1)
}

impl Net {
    fn pion_idle(&mut self, until: i64) {
        while self.now < until {
            let arrival = self.link.keys().next().map(|k| k.0);
            let next = [arrival, self.pion.next(), self.foreign.next()].into_iter().flatten().min();
            if next.is_none_or(|t| t > until) {
                self.now = until;
                return;
            }
            let mut once = false;
            self.run("idle", |_| std::mem::replace(&mut once, true));
        }
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let foreign = args.get(2).map(String::as_str);
    std::thread::scope(|threads| {
        let groups = [First::Pion, First::Foreign, First::Both].map(|first| {
            let pion = &args[1];
            threads.spawn(move || {
                for interleaving in [false, true] {
                    for loss in [0, 3, 10] {
                        println!("{}", scenario(pion, foreign, first, interleaving, loss));
                    }
                }
            })
        });
        for group in groups {
            group.join().expect("scenario");
        }
    });
}
