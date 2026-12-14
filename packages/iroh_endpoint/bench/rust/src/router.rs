//! Rust implementation of the source-routed circuit router and circuit table of
//! `packages/iroh_endpoint/src/routing.pion` (same messages, limits, timers and ordering:
//! ordered sets and maps where the Pion code iterates in key order), used as the baseline of
//! the `mesh` workload. Paths are vectors of 32-byte node ids.

use std::collections::{BTreeMap, BTreeSet};

pub type Key = [u8; 32];

pub const MAX_HOPS: usize = 8;
pub const MAX_NODES: usize = 256;
pub const MAX_PACKET: usize = 16384;
const MAX_SEARCHES: usize = 64;
const MAX_SEEN: usize = 512;
const SEARCH_MS: u64 = 3000;
const BACKOFF_BASE_MS: u64 = 3000;
const BACKOFF_MAX_MS: u64 = 60000;
const MAX_TARGET_OFFERS: u8 = 2;
const IDLE_MS: u64 = 45000;
const PROBE_MS: u64 = 1000;
const DEAD_MS: u64 = 6000;
pub const UNKNOWN_RTT: u64 = u64::MAX;
const CONTEXT: &str = "pion iroh_endpoint mesh circuit v1";

pub fn circuit(realm: Key, policy: Key, path: &[Key]) -> Key {
    let mut h = blake3::Hasher::new_derive_key(CONTEXT);
    h.update(&realm);
    h.update(&policy);
    if path.first() < path.last() {
        for n in path {
            h.update(n);
        }
    } else {
        for n in path.iter().rev() {
            h.update(n);
        }
    }
    *h.finalize().as_bytes()
}

#[derive(Clone, Debug)]
pub enum Message {
    Discover { request: u64, target: Key, path: Vec<Key> },
    Offer { request: u64, path: Vec<Key>, cursor: usize },
    Data { path: Vec<Key>, cursor: usize, packet: Vec<u8> },
    Broken { path: Vec<Key>, cursor: usize },
    Probe { path: Vec<Key>, cursor: usize, request: u64, reply: bool },
}

#[derive(Clone, Debug)]
pub struct Frame {
    pub realm: Key,
    pub message: Message,
}

pub enum Action {
    Send(Key, Frame),
    Deliver(Key, Vec<u8>, Key),
}

#[derive(Clone, Debug)]
pub struct Route {
    pub path: Vec<Key>,
    pub rtt_ms: u64,
    pub until: u64,
    pub last_good: u64,
    pub probes: Vec<(u64, u64)>,
    pub next_probe: u64,
    pub baseline_ms: u64,
    pub slow_samples: u32,
    pub good_samples: u32,
    pub peer_seen: bool,
}

struct Search {
    satisfied: bool,
    request: u64,
    started: u64,
}

#[derive(Clone, Copy)]
struct Seen {
    best_len: usize,
    offers: u8,
    until: u64,
}

struct Backoff {
    until: u64,
    step_ms: u64,
    tried: BTreeSet<Key>,
}

pub struct Router {
    me: Key,
    realm: Key,
    policy: Key,
    allowed: BTreeSet<Key>,
    transit: BTreeSet<Key>,
    neighbors: BTreeSet<Key>,
    routes: BTreeMap<Key, Vec<Route>>,
    searches: BTreeMap<Key, Search>,
    backoff: BTreeMap<Key, Backoff>,
    direct_dead_until: BTreeMap<Key, u64>,
    seen: BTreeMap<(Key, u64), Seen>,
    forward: BTreeMap<(Key, u64), (Message, u64)>,
    next_request: u64,
    active: BTreeMap<Key, u64>,
    optimize_after: BTreeMap<Key, u64>,
    search_after: BTreeMap<Key, u64>,
    bootstrap_after: BTreeMap<Key, u64>,
}

impl Router {
    pub fn new(me: Key, realm: Key, policy: Key) -> Router {
        Router {
            me,
            realm,
            policy,
            allowed: BTreeSet::from([me]),
            transit: BTreeSet::new(),
            neighbors: BTreeSet::new(),
            routes: BTreeMap::new(),
            searches: BTreeMap::new(),
            backoff: BTreeMap::new(),
            direct_dead_until: BTreeMap::new(),
            seen: BTreeMap::new(),
            forward: BTreeMap::new(),
            next_request: 1,
            active: BTreeMap::new(),
            optimize_after: BTreeMap::new(),
            search_after: BTreeMap::new(),
            bootstrap_after: BTreeMap::new(),
        }
    }

    fn send(&self, to: Key, message: Message) -> Action {
        Action::Send(to, Frame { realm: self.realm, message })
    }

    pub fn directory(&mut self, nodes: &[Key]) -> Result<(), &'static str> {
        let mut next = BTreeSet::from([self.me]);
        let mut transit = BTreeSet::new();
        for n in nodes {
            if *n != self.me {
                transit.insert(*n);
            }
            next.insert(*n);
            if next.len() > MAX_NODES {
                return Err("too many mesh nodes");
            }
        }
        transit.insert(self.me);
        if self.allowed == next && self.transit == transit {
            return Ok(());
        }
        self.allowed = next;
        self.transit = transit;
        let (allowed, tr) = (&self.allowed, &self.transit);
        self.forward.retain(|_, (m, _)| matches!(m, Message::Discover { path, target, .. }
            if allowed.contains(target) && path.iter().all(|n| allowed.contains(n)) && path.iter().skip(1).all(|n| tr.contains(n))));
        self.bootstrap_after.retain(|n, _| allowed.contains(n));
        self.neighbors.retain(|n| allowed.contains(n));
        self.routes.retain(|_, rs| {
            rs.retain(|r| r.path.iter().all(|n| allowed.contains(n)) && r.path.iter().skip(1).take(r.path.len().saturating_sub(2)).all(|n| tr.contains(n)));
            !rs.is_empty()
        });
        self.searches.retain(|n, _| allowed.contains(n));
        self.backoff.retain(|n, _| allowed.contains(n));
        self.direct_dead_until.retain(|n, _| allowed.contains(n));
        self.active.retain(|n, _| allowed.contains(n));
        self.optimize_after.retain(|n, _| allowed.contains(n));
        self.search_after.retain(|n, _| allowed.contains(n));
        self.seen.retain(|(n, _), _| allowed.contains(n));
        Ok(())
    }

    pub fn link_up(&mut self, node: Key) -> bool {
        if node != self.me && self.allowed.contains(&node) && self.neighbors.insert(node) {
            self.backoff.remove(&node);
            true
        } else {
            false
        }
    }

    pub fn link_down(&mut self, node: Key) {
        self.neighbors.remove(&node);
        let mut lost = Vec::new();
        self.routes.retain(|t, rs| {
            let before = rs.len();
            rs.retain(|r| r.path.get(1) != Some(&node));
            if rs.len() != before {
                lost.push(*t);
            }
            !rs.is_empty()
        });
        for t in lost {
            if self.searches.get(&t).is_some_and(|s| s.satisfied) {
                self.searches.remove(&t);
            }
        }
        self.forward.retain(|_, (m, _)| !matches!(m, Message::Discover { path, .. } if path.contains(&node)));
    }

    pub fn neighbor_ready(&mut self, node: Key, now: u64) -> Vec<Action> {
        self.expire(now);
        let mut actions = vec![];
        for (&target, s) in &self.searches {
            if s.satisfied {
                continue;
            }
            let direct_shortcut = self.routes(&target).is_empty()
                && self.neighbors.contains(&target)
                && !self.direct_dead_until.get(&target).is_some_and(|u| now < *u);
            if direct_shortcut && node != target {
                continue;
            }
            if node == target && self.routes(&target).iter().any(|r| r.path == [self.me, target]) {
                continue;
            }
            actions.push(self.send(node, Message::Discover { request: s.request, target, path: vec![self.me] }));
        }
        let wake: Vec<Key> = self
            .backoff
            .iter()
            .filter(|(t, b)| self.active.contains_key(*t) && self.routes(t).is_empty() && !self.searches.contains_key(*t) && !b.tried.contains(&node))
            .map(|(t, _)| *t)
            .collect();
        for target in wake {
            if self.searches.len() >= MAX_SEARCHES {
                break;
            }
            if let Some(b) = self.backoff.get_mut(&target) {
                b.tried.insert(node);
            }
            let request = self.next_request;
            self.next_request += 1;
            self.searches.insert(target, Search { satisfied: false, request, started: now });
            actions.push(self.send(node, Message::Discover { request, target, path: vec![self.me] }));
        }
        for (m, _) in self.forward.values() {
            if let Message::Discover { path, target, .. } = m {
                if self.neighbors.contains(target) && node != *target {
                    continue;
                }
                if !path.contains(&node) {
                    actions.push(self.send(node, m.clone()));
                }
            }
        }
        actions
    }

    pub fn route_preferences(&self) -> Vec<(Key, Vec<Key>)> {
        self.allowed
            .iter()
            .filter(|n| **n != self.me)
            .map(|n| (*n, self.routes(n).iter().map(|r| circuit(self.realm, self.policy, &r.path)).collect()))
            .collect()
    }

    pub fn routes(&self, target: &Key) -> &[Route] {
        self.routes.get(target).map(Vec::as_slice).unwrap_or(&[])
    }

    pub fn expire(&mut self, now: u64) {
        self.forward.retain(|_, (_, until)| *until > now);
        self.routes.retain(|_, rs| {
            rs.retain(|r| r.until > now);
            !rs.is_empty()
        });
        let expired: Vec<(Key, bool)> =
            self.searches.iter().filter(|(_, s)| now.saturating_sub(s.started) >= SEARCH_MS).map(|(t, s)| (*t, s.satisfied)).collect();
        for (target, satisfied) in expired {
            self.searches.remove(&target);
            if !satisfied && self.routes(&target).is_empty() {
                match self.backoff.get_mut(&target) {
                    Some(prev) if now < prev.until => {}
                    Some(prev) => {
                        let step = prev.step_ms.saturating_mul(2).min(BACKOFF_MAX_MS);
                        prev.until = now.saturating_add(step);
                        prev.step_ms = step;
                        prev.tried.extend(self.neighbors.iter().copied());
                    }
                    None => {
                        self.backoff.insert(target, Backoff { until: now.saturating_add(BACKOFF_BASE_MS), step_ms: BACKOFF_BASE_MS, tried: self.neighbors.clone() });
                    }
                }
            }
        }
        self.seen.retain(|_, s| s.until > now);
        self.active.retain(|_, u| *u > now);
        let active = &self.active;
        self.backoff.retain(|n, b| now < b.until || active.contains_key(n));
        self.direct_dead_until.retain(|_, u| *u > now);
        self.bootstrap_after.retain(|n, _| active.contains_key(n));
        self.optimize_after.retain(|n, _| active.contains_key(n));
        self.search_after.retain(|n, _| active.contains_key(n));
    }

    fn path_ok(&self, path: &[Key]) -> bool {
        !path.is_empty()
            && path.len() <= MAX_HOPS + 1
            && path.iter().all(|n| self.allowed.contains(n))
            && path.iter().skip(1).take(path.len().saturating_sub(2)).all(|n| self.transit.contains(n))
            && path.iter().collect::<BTreeSet<_>>().len() == path.len()
    }

    fn install(&mut self, path: Vec<Key>, rtt_ms: u64, now: u64) {
        let Some(target) = path.last().copied() else { return };
        if path.len() < 2 || path[0] != self.me || !self.neighbors.contains(&path[1]) {
            return;
        }
        self.backoff.remove(&target);
        let rs = self.routes.entry(target).or_default();
        if let Some(r) = rs.iter_mut().find(|r| r.path == path) {
            r.until = now.saturating_add(IDLE_MS);
            if rtt_ms != UNKNOWN_RTT {
                r.rtt_ms = rtt_ms;
                r.last_good = now;
            }
            return;
        }
        rs.push(Route {
            path,
            rtt_ms,
            until: now.saturating_add(IDLE_MS),
            last_good: now,
            probes: vec![],
            next_probe: now,
            baseline_ms: rtt_ms,
            slow_samples: 0,
            good_samples: 0,
            peer_seen: false,
        });
        rs.truncate(2);
    }

    pub fn discover(&mut self, target: Key, now: u64) -> Vec<Action> {
        self.expire(now);
        if target == self.me
            || !self.allowed.contains(&target)
            || self.searches.contains_key(&target)
            || self.searches.len() >= MAX_SEARCHES
            || self.backoff.get(&target).is_some_and(|b| now < b.until)
        {
            return vec![];
        }
        let request = self.next_request;
        self.next_request += 1;
        self.searches.insert(target, Search { satisfied: false, request, started: now });
        let blackholed = self.direct_dead_until.get(&target).is_some_and(|u| now < *u);
        if self.routes(&target).is_empty() && self.neighbors.contains(&target) && !blackholed {
            return vec![self.send(target, Message::Discover { request, target, path: vec![self.me] })];
        }
        let has_direct = self.routes(&target).iter().any(|r| r.path == [self.me, target]);
        self.neighbors
            .iter()
            .filter(|n| !(has_direct && **n == target))
            .map(|n| self.send(*n, Message::Discover { request, target, path: vec![self.me] }))
            .collect()
    }

    pub fn packet(&mut self, target: Key, packet: Vec<u8>, now: u64) -> Vec<Action> {
        let b = circuit(self.realm, self.policy, &[]);
        self.packet_on(target, packet, b, now)
    }

    pub fn packet_on(&mut self, target: Key, packet: Vec<u8>, requested: Key, now: u64) -> Vec<Action> {
        self.expire(now);
        if packet.is_empty() || packet.len() > MAX_PACKET || target == self.me || !self.allowed.contains(&target) {
            return vec![];
        }
        self.active.insert(target, now.saturating_add(IDLE_MS));
        let bootstrap = circuit(self.realm, self.policy, &[]);
        let (realm, policy) = (self.realm, self.policy);
        let Some(rs) = self.routes.get_mut(&target).filter(|rs| !rs.is_empty()) else {
            return self.discover(target, now);
        };
        rs[0].until = now.saturating_add(IDLE_MS);
        let preferred = rs[0].path.clone();
        let preferred_seen = rs[0].peer_seen;
        let chosen = if requested == bootstrap {
            Some(preferred.clone())
        } else {
            rs.iter().find(|r| circuit(realm, policy, &r.path) == requested).map(|r| r.path.clone())
        };
        let mut actions = vec![];
        if let Some(path) = chosen.clone() {
            actions.push(self.send(path[1], Message::Data { path, cursor: 1, packet: packet.clone() }));
        }
        if !preferred_seen && chosen.as_ref() != Some(&preferred) && now >= *self.bootstrap_after.get(&target).unwrap_or(&0) {
            self.bootstrap_after.insert(target, now.saturating_add(1000));
            actions.push(self.send(preferred[1], Message::Data { path: preferred, cursor: 1, packet }));
        }
        actions
    }

    pub fn tick(&mut self, now: u64) -> Vec<Action> {
        self.expire(now);
        let mut actions = vec![];
        for target in self.active.keys().copied().collect::<Vec<_>>() {
            if let Some(rs) = self.routes.get_mut(&target) {
                let mut direct_died = false;
                rs.retain(|r| {
                    let alive = now.saturating_sub(r.last_good) < DEAD_MS;
                    if !alive && r.path.len() == 2 {
                        direct_died = true;
                    }
                    alive
                });
                if direct_died {
                    self.direct_dead_until.insert(target, now.saturating_add(IDLE_MS));
                }
                for r in rs.iter_mut() {
                    if now < r.next_probe {
                        continue;
                    }
                    r.probes.retain(|(_, at)| now.saturating_sub(*at) < DEAD_MS);
                    let request = self.next_request;
                    self.next_request += 1;
                    r.probes.push((request, now));
                    r.next_probe = now.saturating_add(PROBE_MS - (now - r.next_probe) % PROBE_MS);
                    actions.push(Action::Send(r.path[1], Frame { realm: self.realm, message: Message::Probe { path: r.path.clone(), cursor: 1, request, reply: false } }));
                }
                if rs.is_empty() {
                    self.routes.remove(&target);
                }
            }
            if let Some(rs) = self.routes.get_mut(&target) {
                if rs.len() == 2
                    && rs[0].slow_samples >= 3
                    && rs[1].good_samples >= 3
                    && rs[1].slow_samples == 0
                    && rs[1].rtt_ms.saturating_add(10) < rs[0].rtt_ms.saturating_mul(4) / 5
                    && now >= *self.optimize_after.get(&target).unwrap_or(&0)
                {
                    rs.swap(0, 1);
                    self.optimize_after.insert(target, now.saturating_add(30000));
                }
            }
            let needs_candidate = self.routes(&target).len() == 1 && self.routes(&target)[0].slow_samples > 0;
            if needs_candidate
                && now >= *self.optimize_after.get(&target).unwrap_or(&0)
                && now >= *self.search_after.get(&target).unwrap_or(&0)
                && self.searches.get(&target).is_none_or(|s| s.satisfied)
            {
                if self.searches.get(&target).is_some_and(|s| s.satisfied) {
                    self.searches.remove(&target);
                }
                actions.extend(self.discover(target, now));
                if self.searches.contains_key(&target) {
                    self.search_after.insert(target, now.saturating_add(10000));
                }
            }
            if self.routes(&target).is_empty() {
                actions.extend(self.discover(target, now));
            }
        }
        actions
    }

    pub fn receive(&mut self, from: Key, frame: Frame, now: u64) -> Vec<Action> {
        self.expire(now);
        if frame.realm != self.realm || !self.neighbors.contains(&from) {
            return vec![];
        }
        match frame.message {
            Message::Discover { request, target, path } => {
                let n = path.len();
                if !self.path_ok(&path)
                    || path.contains(&self.me)
                    || path.last() != Some(&from)
                    || n > MAX_HOPS
                    || !self.allowed.contains(&target)
                    || (n > 1 && !self.transit.contains(&from))
                    || (target != self.me && !self.transit.contains(&self.me))
                {
                    return vec![];
                }
                let key = (path[0], request);
                let prev = self.seen.get(&key).copied();
                if target == self.me {
                    if prev.is_some_and(|s| s.offers >= MAX_TARGET_OFFERS) {
                        return vec![];
                    }
                } else if prev.is_some_and(|s| s.best_len <= n) {
                    return vec![];
                }
                if prev.is_none() && self.seen.len() >= MAX_SEEN {
                    return vec![];
                }
                let updated = match prev {
                    Some(mut s) => {
                        s.best_len = s.best_len.min(n);
                        if target == self.me {
                            s.offers = s.offers.saturating_add(1);
                        }
                        s.until = now.saturating_add(SEARCH_MS);
                        s
                    }
                    None => Seen { best_len: n, offers: u8::from(target == self.me), until: now.saturating_add(SEARCH_MS) },
                };
                self.seen.insert(key, updated);
                let mut path = path;
                path.push(self.me);
                if target == self.me {
                    self.install(path.iter().rev().copied().collect(), UNKNOWN_RTT, now);
                    return vec![self.send(from, Message::Offer { request, cursor: path.len() - 2, path })];
                }
                if path.len() > MAX_HOPS {
                    return vec![];
                }
                if self.neighbors.contains(&target) && !path.contains(&target) {
                    return vec![self.send(target, Message::Discover { request, target, path })];
                }
                if self.forward.len() < MAX_SEARCHES || self.forward.contains_key(&key) {
                    self.forward.insert(key, (Message::Discover { request, target, path: path.clone() }, now.saturating_add(SEARCH_MS)));
                }
                self.neighbors.iter().filter(|nb| !path.contains(nb)).map(|nb| self.send(*nb, Message::Discover { request, target, path: path.clone() })).collect()
            }
            Message::Offer { request, path, cursor } => {
                let i = cursor;
                if !self.path_ok(&path) || path.get(i) != Some(&self.me) || path.get(i + 1) != Some(&from) {
                    return vec![];
                }
                if i == 0 {
                    let target = *path.last().unwrap();
                    if let Some(s) = self.searches.get(&target) {
                        if s.request == request {
                            let started = s.started;
                            let new_candidate = !self.routes(&target).iter().any(|r| r.path == path);
                            let candidate = path.clone();
                            self.install(path, now.saturating_sub(started), now);
                            if new_candidate && self.routes(&target).iter().any(|r| r.path == candidate) {
                                if let Some(s) = self.searches.get_mut(&target) {
                                    s.satisfied = true;
                                }
                            }
                        }
                    }
                    vec![]
                } else {
                    if !self.neighbors.contains(&path[i - 1]) {
                        return vec![];
                    }
                    self.forward.remove(&(path[0], request));
                    let to = path[i - 1];
                    vec![self.send(to, Message::Offer { request, path, cursor: cursor - 1 })]
                }
            }
            Message::Data { path, cursor, packet } => {
                let i = cursor;
                if !self.path_ok(&path) || i == 0 || path.get(i) != Some(&self.me) || path.get(i - 1) != Some(&from) || packet.is_empty() || packet.len() > MAX_PACKET {
                    return vec![];
                }
                if i + 1 == path.len() {
                    let source = path[0];
                    let reverse: Vec<Key> = path.iter().rev().copied().collect();
                    self.install(reverse.clone(), UNKNOWN_RTT, now);
                    if let Some(r) = self.routes.get_mut(&source).and_then(|rs| rs.iter_mut().find(|r| r.path == reverse)) {
                        r.peer_seen = true;
                    }
                    return vec![Action::Deliver(source, packet, circuit(self.realm, self.policy, &path))];
                }
                let next = path[i + 1];
                if self.neighbors.contains(&next) {
                    vec![self.send(next, Message::Data { path, cursor: cursor + 1, packet })]
                } else {
                    vec![self.send(from, Message::Broken { path, cursor: cursor - 1 })]
                }
            }
            Message::Broken { path, cursor } => {
                let i = cursor;
                if !self.path_ok(&path) || path.get(i) != Some(&self.me) || path.get(i + 1) != Some(&from) {
                    return vec![];
                }
                if i > 0 {
                    if !self.neighbors.contains(&path[i - 1]) {
                        return vec![];
                    }
                    let to = path[i - 1];
                    return vec![self.send(to, Message::Broken { path, cursor: cursor - 1 })];
                }
                let target = *path.last().unwrap();
                let mut removed = false;
                if let Some(rs) = self.routes.get_mut(&target) {
                    let before = rs.len();
                    rs.retain(|r| r.path != path);
                    removed = rs.len() != before;
                    if rs.is_empty() {
                        self.routes.remove(&target);
                    }
                }
                if removed && self.searches.get(&target).is_some_and(|s| s.satisfied) {
                    self.searches.remove(&target);
                }
                if self.routes(&target).is_empty() { self.discover(target, now) } else { vec![] }
            }
            Message::Probe { path, cursor, request, reply } => {
                let i = cursor;
                if !self.path_ok(&path) || path.get(i) != Some(&self.me) {
                    return vec![];
                }
                if reply {
                    if path.get(i + 1) != Some(&from) {
                        return vec![];
                    }
                    if i == 0 {
                        let target = *path.last().unwrap();
                        let mut direct_ok = false;
                        if let Some(r) = self.routes.get_mut(&target).and_then(|rs| rs.iter_mut().find(|r| r.path == path)) {
                            if let Some(index) = r.probes.iter().position(|(nonce, _)| *nonce == request) {
                                let (_, at) = r.probes.remove(index);
                                let sample = now.saturating_sub(at);
                                r.rtt_ms = if r.rtt_ms == UNKNOWN_RTT { sample } else { r.rtt_ms.saturating_mul(3).saturating_add(sample) / 4 };
                                r.last_good = now;
                                direct_ok = path.len() == 2;
                                r.baseline_ms = r.baseline_ms.min(sample);
                                if sample > r.baseline_ms.saturating_mul(3).saturating_add(100) {
                                    r.slow_samples += 1;
                                    r.good_samples = 0;
                                } else {
                                    r.slow_samples = 0;
                                    r.good_samples += 1;
                                }
                            }
                        }
                        if direct_ok {
                            self.direct_dead_until.remove(&target);
                        }
                        return vec![];
                    }
                    if !self.neighbors.contains(&path[i - 1]) {
                        return vec![];
                    }
                    let to = path[i - 1];
                    return vec![self.send(to, Message::Probe { path, cursor: cursor - 1, request, reply: true })];
                }
                if i == 0 || path.get(i - 1) != Some(&from) {
                    return vec![];
                }
                if i + 1 == path.len() {
                    return vec![self.send(from, Message::Probe { path, cursor: cursor - 1, request, reply: true })];
                }
                if !self.neighbors.contains(&path[i + 1]) {
                    return vec![self.send(from, Message::Broken { path, cursor: cursor - 1 })];
                }
                let to = path[i + 1];
                vec![self.send(to, Message::Probe { path, cursor: cursor + 1, request, reply: false })]
            }
        }
    }
}

pub fn circuit_address(realm: Key, peer: Key, c: Key) -> [u8; 96] {
    let mut a = [0u8; 96];
    a[..32].copy_from_slice(&realm);
    a[32..64].copy_from_slice(&peer);
    a[64..].copy_from_slice(&c);
    a
}

pub struct Table {
    realm: Key,
    policy: Key,
    preferred: BTreeMap<Key, Vec<Key>>,
}

impl Table {
    pub fn new(realm: Key, policy: Key) -> Table {
        Table { realm, policy, preferred: BTreeMap::new() }
    }

    pub fn address(&self, peer: Key) -> [u8; 96] {
        circuit_address(self.realm, peer, circuit(self.realm, self.policy, &[]))
    }

    pub fn update_routes(&mut self, routes: &[(Key, Vec<Key>)]) {
        self.preferred.clear();
        for (peer, cs) in routes.iter().take(MAX_NODES) {
            let mut c = cs.clone();
            c.truncate(2);
            self.preferred.insert(*peer, c);
        }
    }

    fn split(&self, addr: &[u8; 96]) -> Option<(Key, Key)> {
        if addr[..32] != self.realm {
            return None;
        }
        Some((addr[32..64].try_into().unwrap(), addr[64..].try_into().unwrap()))
    }

    pub fn selectable(&self, addr: &[u8; 96]) -> bool {
        let Some((peer, c)) = self.split(addr) else { return false };
        match self.preferred.get(&peer).and_then(|cs| cs.first()) {
            Some(first) => *first == c,
            None => c == circuit(self.realm, self.policy, &[]),
        }
    }

    pub fn routed(&self, addr: &[u8; 96]) -> bool {
        let Some((peer, c)) = self.split(addr) else { return false };
        self.preferred.get(&peer).is_some_and(|cs| !cs.is_empty() && (c == circuit(self.realm, self.policy, &[]) || cs.contains(&c)))
    }

    pub fn withdrawn(&self, addr: &[u8; 96]) -> bool {
        let Some((peer, c)) = self.split(addr) else { return false };
        if c == circuit(self.realm, self.policy, &[]) {
            return false;
        }
        !self.preferred.get(&peer).is_some_and(|cs| cs.contains(&c))
    }
}
