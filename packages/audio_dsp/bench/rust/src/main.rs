//! Standalone Rust baseline matching `packages/audio_dsp`:
//! uniform partitioned overlap-save NLMS AEC + adaptive RTP jitter buffer,
//! running 300 frames (6 s at 48 kHz) with identical deterministic output.

use std::collections::VecDeque;
use std::sync::OnceLock;

const B: usize = 64;
const N: usize = 2 * B;
const P: usize = 40;
const MIC_DELAY: usize = 34;
const HISTORY: usize = 12800;
const SEARCH: usize = 8192;
const WINDOW: usize = 960;

#[derive(Clone, Copy, Default)]
struct Complex {
    re: f32,
    im: f32,
}
impl Complex {
    fn product(self, b: Self) -> Self {
        Self {
            re: self.re * b.re - self.im * b.im,
            im: self.im * b.re + self.re * b.im,
        }
    }
    fn power(self) -> f32 {
        self.re * self.re + self.im * self.im
    }
}
const ZERO: Complex = Complex { re: 0., im: 0. };

fn fft(a: &mut [Complex; N], inverse: bool) {
    static ROOTS: OnceLock<[Complex; B]> = OnceLock::new();
    let roots = ROOTS.get_or_init(|| {
        std::array::from_fn(|k| {
            let (im, re) = (-std::f32::consts::TAU * k as f32 / N as f32).sin_cos();
            Complex { re, im }
        })
    });
    transform(a, roots, inverse);
}

fn transform(a: &mut [Complex], roots: &[Complex], inverse: bool) {
    let size = a.len();
    for i in 0..size {
        let j = i.reverse_bits() >> (usize::BITS - size.trailing_zeros());
        if j > i {
            a.swap(i, j);
        }
    }
    let mut m = 1;
    while m < size {
        for pair in a.chunks_exact_mut(2 * m) {
            for k in 0..m {
                let mut w = roots[k * roots.len() / m];
                if inverse {
                    w.im = -w.im;
                }
                let v = pair[k + m].product(w);
                let u = pair[k];
                pair[k] = Complex {
                    re: u.re + v.re,
                    im: u.im + v.im,
                };
                pair[k + m] = Complex {
                    re: u.re - v.re,
                    im: u.im - v.im,
                };
            }
        }
        m *= 2;
    }
    if inverse {
        let s = 1.0 / size as f32;
        for v in a {
            v.re *= s;
            v.im *= s;
        }
    }
}

fn taps() -> &'static [f32; 37] {
    static FIR: OnceLock<[f32; 37]> = OnceLock::new();
    FIR.get_or_init(|| {
        let mut h = std::array::from_fn(|i| {
            let a = (i as f32 - 18.) * std::f32::consts::PI;
            if i == 18 {
                7. / 24.
            } else {
                (a * 7. / 24.).sin() / a * (0.5 + 0.5 * (a / 18.).cos())
            }
        });
        let norm: f32 = h.iter().sum();
        for v in &mut h {
            *v /= norm;
        }
        h
    })
}

fn dot(x: &[f32], y: &[f32]) -> f32 {
    x.iter().zip(y).map(|(a, b)| a * b).sum()
}

fn partition_rate(p: usize) -> f32 {
    match p {
        0 => 10.,
        1..=5 => 2.,
        _ => 1.,
    }
}

fn error_power(m: &[f32], y: &[f32]) -> f32 {
    m.iter().zip(y).map(|(a, b)| (a - b).powi(2)).sum()
}

struct Analysis {
    history: [f32; 37],
    phase: usize,
    dc: f32,
}
impl Default for Analysis {
    fn default() -> Self {
        Self {
            history: [0.; 37],
            phase: 0,
            dc: 0.,
        }
    }
}
impl Analysis {
    fn push(&mut self, s: i16) -> Option<f32> {
        let hp = s as f32 - self.dc;
        self.dc += 0.01042 * hp;
        self.history.copy_within(1.., 0);
        self.history[36] = hp;
        self.phase = (self.phase + 1) % 3;
        (self.phase == 0).then(|| dot(&self.history, taps()))
    }
}

struct Filter {
    input: Vec<[Complex; N]>,
    weights: Vec<[Complex; N]>,
    shadow: Vec<[Complex; N]>,
    head: usize,
    previous: [f32; B],
    constraint: usize,
}
impl Default for Filter {
    fn default() -> Self {
        Self {
            input: vec![[ZERO; N]; P],
            weights: vec![[ZERO; N]; P],
            shadow: vec![[ZERO; N]; P],
            head: 0,
            previous: [0.; B],
            constraint: 0,
        }
    }
}
impl Filter {
    fn block(&mut self, x: &[f32], mic: &[f32], out: &mut [f32], trial: &mut [f32]) {
        self.head = (self.head + P - 1) % P;
        let input = &mut self.input[self.head];
        for (v, &sample) in input.iter_mut().zip(self.previous.iter().chain(x)) {
            *v = Complex { re: sample, im: 0. };
        }
        self.previous.copy_from_slice(x);
        fft(input, false);
        let mut y = [ZERO; N];
        let mut background = [ZERO; N];
        let mut power = [1e7; N];
        for (p, h) in self.weights.iter().enumerate() {
            let u = &self.input[(self.head + p) % P];
            let pr = partition_rate(p);
            for k in 0..N {
                let v = u[k].product(h[k]);
                y[k].re += v.re;
                y[k].im += v.im;
                let w = u[k].product(self.shadow[p][k]);
                background[k].re += w.re;
                background[k].im += w.im;
                power[k] += u[k].power() * pr;
            }
        }
        fft(&mut y, true);
        fft(&mut background, true);
        let mut err = [ZERO; N];
        for i in 0..B {
            out[i] = y[B + i].re;
            trial[i] = background[B + i].re;
            err[B + i].re = mic[i] - trial[i];
        }
        let excitation = dot(x, x);
        if excitation < 1e4 {
            return;
        }
        let rate = (8. * excitation / (dot(mic, mic) + 1.)).min(1.) * 0.85;
        let regularizer = power.iter().sum::<f32>() * (0.002 / N as f32);
        fft(&mut err, false);
        for k in 0..N {
            let step = rate / (power[k] + regularizer);
            err[k].re *= step;
            err[k].im *= step;
        }
        for (p, h) in self.shadow.iter_mut().enumerate() {
            let u = &self.input[(self.head + p) % P];
            let pr = partition_rate(p);
            for k in 0..N {
                let v = Complex {
                    re: u[k].re,
                    im: -u[k].im,
                }
                .product(err[k]);
                h[k].re += v.re * pr;
                h[k].im += v.im * pr;
                let norm = h[k].power();
                if !norm.is_finite() || norm > 64. {
                    h[k] = ZERO;
                }
            }
            if p == 0 || p == self.constraint {
                fft(h, true);
                h[B..].fill(ZERO);
                fft(h, false);
            }
        }
        self.constraint = (self.constraint + 1) % P;
    }
}

struct DelaySearch {
    mic: [f32; WINDOW],
    x: Vec<Complex>,
    y: Vec<Complex>,
    peaks: Vec<f32>,
    votes: u8,
    candidate: usize,
    streak: u8,
}
impl Default for DelaySearch {
    fn default() -> Self {
        Self {
            mic: [0.; WINDOW],
            x: vec![ZERO; SEARCH],
            y: vec![ZERO; SEARCH],
            peaks: vec![0.; 7201],
            votes: 0,
            candidate: 0,
            streak: 0,
        }
    }
}
impl DelaySearch {
    fn vote(&mut self, far: &[f32]) -> Option<usize> {
        let power = dot(&self.mic, &self.mic);
        let window = &far[HISTORY - SEARCH..];
        if power < 1e6 || dot(window, window) < 1e6 {
            return None;
        }
        static ROOTS: OnceLock<Vec<Complex>> = OnceLock::new();
        let roots = ROOTS.get_or_init(|| {
            (0..SEARCH / 2)
                .map(|k| {
                    let (im, re) = (-std::f32::consts::TAU * k as f32 / SEARCH as f32).sin_cos();
                    Complex { re, im }
                })
                .collect()
        });
        for (v, &x) in self.x.iter_mut().zip(window) {
            *v = Complex { re: x, im: 0. };
        }
        self.y.fill(ZERO);
        for (i, &y) in self.mic.iter().enumerate() {
            let edge = i.min(WINDOW - 1 - i).min(80) as f32 / 80.;
            self.y[SEARCH - WINDOW + i].re = y * edge;
        }
        transform(&mut self.x, roots, false);
        transform(&mut self.y, roots, false);
        for (x, y) in self.x.iter_mut().zip(&self.y) {
            x.im = -x.im;
            let cross = x.product(*y);
            let scale = 1. / (cross.power() + 1e12).sqrt();
            *x = Complex {
                re: cross.re * scale,
                im: cross.im * scale,
            };
        }
        transform(&mut self.x, roots, true);
        if self.votes == 0 {
            self.peaks.fill(0.);
            self.streak = 0;
        }
        self.votes = self.votes.saturating_add(1);
        let mut best = [(0.02f32, 0usize, 0f32); 8];
        for d in 16..=7200 {
            let score =
                self.x[d].re.abs() + 0.35 * (self.x[d - 1].re.abs() + self.x[d + 1].re.abs());
            self.peaks[d] = 0.80 * self.peaks[d] + 0.5 * score;
            let rank = score + self.peaks[d];
            if score > 0.02 && rank > best[0].0 {
                let mut i = 0;
                while i + 1 < best.len() && rank > best[i + 1].0 {
                    best[i] = best[i + 1];
                    i += 1;
                }
                best[i] = (rank, d, score);
            }
        }
        for (_, d, score) in best {
            if d == 0 {
                continue;
            }
            let x = &far[HISTORY - WINDOW - d..HISTORY - d];
            let support = dot(x, &self.mic).abs() / (power * dot(x, x) + 1.).sqrt();
            self.peaks[d] += score * support;
        }
        let mut peak = 0.;
        let mut lag = 0;
        for d in 16..=7200 {
            if self.peaks[d] > peak {
                peak = self.peaks[d];
                lag = d;
            }
        }
        self.streak = if lag.abs_diff(self.candidate) <= 2 {
            self.streak.saturating_add(1)
        } else {
            1
        };
        self.candidate = lag;
        (self.votes >= 5 && self.streak >= 3 && (peak > 0.4 || (self.votes >= 12 && peak > 0.12)))
            .then_some(lag)
    }
}

#[derive(Default)]
struct Echo {
    low_latency: bool,
    at_us: Option<u64>,
    far: VecDeque<f32>,
    render: Analysis,
    capture: Analysis,
    delay: Option<usize>,
    search: DelaySearch,
    bad: usize,
    reset_bad: bool,
    wins: usize,
    mix: f32,
    drift: f32,
    filter: Filter,
    full: VecDeque<f32>,
    synthesis: [f32; 13],
    low: [f32; 13],
    gain: f32,
    frames: usize,
    rendered: usize,
    active: bool,
    strong_near: bool,
    converged: bool,
}
impl Echo {
    fn observe_mismatch(&mut self, freeze: bool, mismatch: bool) {
        if freeze || mismatch {
            self.bad = self.bad.saturating_add(1);
            if !freeze && self.bad >= 5 && !self.reset_bad {
                self.reset_bad = true;
                self.filter.weights.fill([ZERO; N]);
                self.converged = false;
            }
        } else {
            self.reset_bad = false;
            self.bad = 0;
            self.search.votes = 0;
        }
    }
    fn reference(&mut self, frame: &[i16], now_us: u64) {
        if self.at_us.is_some_and(|t| now_us.saturating_sub(t) > 500_000) {
            self.render = Analysis::default();
            self.far.clear();
            self.delay = None;
            self.search.votes = 0;
            self.search.mic.fill(0.);
            self.rendered = 0;
        }
        self.at_us = Some(now_us);
        if self.far.is_empty() {
            self.far.resize(HISTORY, 0.);
        }
        self.rendered = self.rendered.saturating_add(frame.len());
        for &s in frame {
            if let Some(v) = self.render.push(s) {
                self.far.pop_front();
                self.far.push_back(v);
            }
        }
    }
    fn track(&mut self, mic: &[f32]) {
        self.search.mic.copy_within(320.., 0);
        self.search.mic[WINDOW - 320..].copy_from_slice(mic);
        if self.delay.is_none() {
            let far = self.far.make_contiguous();
            let recent = &far[HISTORY - 320..];
            let active = dot(recent, recent) > 1e5 && dot(mic, mic) > 1e5;
            if active && !self.active && self.search.votes >= 16 {
                self.search.votes = 0;
            }
            self.active = active;
            let interval = if self.search.votes >= 16 { 8 } else { 2 };
            if self.frames < 3 || self.frames % interval != 0 {
                return;
            }
        } else if self.bad < 5 || self.frames % (if self.low_latency { 3 } else { 4 }) != 0 {
            return;
        }
        let Some(lag) = self.search.vote(self.far.make_contiguous()) else {
            return;
        };
        if let Some(old) = self.delay {
            if old.abs_diff(lag) <= 8 && !self.reset_bad {
                return;
            }
            let shift = (lag as isize - old as isize) / B as isize;
            if shift != 0 {
                let n = shift.unsigned_abs().min(P);
                for weights in [&mut self.filter.weights, &mut self.filter.shadow] {
                    if shift > 0 {
                        weights.rotate_left(n);
                        weights[P - n..].fill([ZERO; N]);
                    } else {
                        weights.rotate_right(n);
                        weights[..n].fill([ZERO; N]);
                    }
                }
            } else {
                self.filter.weights.fill([ZERO; N]);
                self.filter.shadow.fill([ZERO; N]);
            }
        } else {
            self.filter.weights.fill([ZERO; N]);
            self.filter.shadow.fill([ZERO; N]);
        }
        self.delay = Some(lag);
        let end = HISTORY - 320 - lag + 16;
        let far = self.far.make_contiguous();
        self.filter.previous.copy_from_slice(&far[end - B..end]);
        for p in 0..P {
            let stop = end - p * B;
            let spectrum = &mut self.filter.input[(self.filter.head + p) % P];
            for (v, &x) in spectrum.iter_mut().zip(&far[stop - N..stop]) {
                *v = Complex { re: x, im: 0. };
            }
            fft(spectrum, false);
        }
        self.drift = 0.;
        self.converged = false;
        self.strong_near = false;
        self.synthesis.fill(0.);
        self.reset_bad = false;
        self.bad = 0;
        self.wins = 0;
        self.mix = 0.;
        self.gain = 0.;
        self.search.votes = 0;
    }
    fn process(&mut self, frame: &mut [i16], now_us: u64) {
        if frame.len() != 960 {
            return;
        }
        let mut mic = [0.; 320];
        if self.full.is_empty() {
            self.full.resize(MIC_DELAY, 0.);
        }
        for (i, s) in frame.iter_mut().enumerate() {
            if let Some(v) = self.capture.push(*s) {
                mic[i / 3] = v;
            }
            self.full.push_back(*s as f32 - self.capture.dc);
            *s = self.full.pop_front().unwrap() as i16;
        }
        if self.at_us.is_none_or(|t| now_us.saturating_sub(t) > 490_000) {
            return;
        }
        if self.rendered < frame.len() {
            for _ in self.rendered..frame.len() {
                if let Some(v) = self.render.push(0) {
                    self.far.pop_front();
                    self.far.push_back(v);
                }
            }
        }
        self.rendered = self.rendered.saturating_sub(frame.len()).min(960 * 5);
        self.frames = self.frames.wrapping_add(1);
        self.track(&mic);
        let Some(delay) = self.delay else { return };
        let far = self.far.make_contiguous();
        let energy = dot(&mic, &mic);
        let center = (delay as f32 + self.drift).round() as usize;
        let score = |d: usize| {
            let start = HISTORY - 320 - d;
            let x = &far[start..start + 320];
            dot(x, &mic).abs() / (dot(x, x) * energy + 1.).sqrt()
        };
        let (left, mid, right) = (score(center - 1), score(center), score(center + 1));
        if mid > 0.55 {
            let delta = if left > mid || right > mid {
                if left > right { -1. } else { 1. }
            } else {
                0.5 * (right - left) / (2. * mid - left - right + 1e-6)
            };
            let target = center as f32 + delta - delay as f32;
            self.drift += ((target - self.drift) * 0.35).clamp(-0.05, 0.05);
            self.drift = self.drift.clamp(16. - delay as f32, 7200. - delay as f32);
        }
        let d = delay as f32 + self.drift;
        let start = HISTORY - 320 - d.floor() as usize + 16;
        let x: [f32; 320] = std::array::from_fn(|i| {
            far[start + i] + d.fract() * (far[start + i - 1] - far[start + i])
        });
        let mut estimate = [0.; 320];
        let mut trial = [0.; 320];
        for i in (0..320).step_by(B) {
            self.filter.block(
                &x[i..i + B],
                &mic[i..i + B],
                &mut estimate[i..i + B],
                &mut trial[i..i + B],
            );
        }
        let residual = error_power(&mic, &estimate);
        let alternate = error_power(&mic, &trial);
        let prediction = dot(&estimate, &estimate);
        let strong = self.converged
            && prediction > 1e4
            && energy > 3. * prediction
            && residual > 0.5 * energy
            && dot(&mic, &estimate).powi(2) < 0.5 * prediction * energy;
        let freeze = self.strong_near && strong;
        self.strong_near = strong;
        if freeze && alternate > residual {
            self.filter.shadow.copy_from_slice(&self.filter.weights);
        }
        let better = if freeze {
            alternate < 0.5 * residual && alternate < 0.5 * energy
        } else {
            alternate < 0.93 * residual && alternate < 0.95 * energy
        };
        if energy > 1e4 && better {
            self.wins += 1;
        } else {
            self.wins = 0;
        }
        if self.wins >= 2 {
            self.filter.weights.copy_from_slice(&self.filter.shadow);
            self.wins = 0;
        }
        self.observe_mismatch(
            freeze,
            energy > 1e4 && residual.min(alternate) >= 0.95 * energy,
        );
        self.converged |= energy > 1e4 && residual < 0.1 * energy;
        let safe = residual < 0.98 * energy;
        let suppress = safe && residual < 0.09 * energy;
        for (i, &sample) in estimate.iter().enumerate() {
            self.synthesis.copy_within(0..12, 1);
            self.mix = if safe {
                (self.mix + 0.04).min(1.)
            } else {
                (self.mix - 0.2).max(0.)
            };
            self.synthesis[0] = sample * self.mix;
            self.low.copy_within(0..12, 1);
            self.low[0] = mic[i];
            for phase in 0..3 {
                let y = taps()
                    .iter()
                    .skip(phase)
                    .step_by(3)
                    .zip(self.synthesis.iter())
                    .map(|(h, s)| h * s)
                    .sum::<f32>()
                    * 3.;
                let low = taps()
                    .iter()
                    .skip(phase)
                    .step_by(3)
                    .zip(self.low.iter())
                    .map(|(h, s)| h * s)
                    .sum::<f32>()
                    * 3.;
                let v = &mut frame[3 * i + phase];
                self.gain = if suppress {
                    0.995 * self.gain + 0.0015
                } else {
                    0.
                };
                *v = (*v as f32 - y - self.gain * (low - y)) as i16;
            }
        }
    }
}

enum PullAction {
    Wait,
    Decode,
    Fec,
    Plc,
}

#[derive(Default)]
struct JitterBuffer {
    packets: Vec<(u16, Vec<u8>)>,
    next: Option<u16>,
    due_us: Option<u64>,
    started: bool,
    buffering: bool,
    extra: usize,
    stable: u8,
    last: Option<(u16, u32, u64)>,
    jitter: f64,
    frame_samples: Option<usize>,
    pending_anchor_us: Option<u64>,
    last_pull_exact: bool,
}
impl JitterBuffer {
    fn receive(&mut self, seq: u16, stamp: u32, payload: &[u8], now_us: u64) {
        if payload.is_empty() || payload.len() > 4096 {
            return;
        }
        if let Some((prev, ts, arrival)) = self.last {
            let delta = seq.wrapping_sub(prev);
            if delta != 1 {
                self.stable = 0;
            }
            if delta == 0 || delta >= 32768 {
                self.insert(seq, payload, now_us);
                return;
            }
            let ticks = stamp.wrapping_sub(ts);
            if ticks >= 1 << 31 {
                return;
            }
            if ticks > 24000 {
                self.stable = 0;
                self.packets.clear();
                self.next = None;
                self.due_us = None;
                self.buffering = false;
                self.started = true;
            } else {
                let transit = now_us.saturating_sub(arrival) as f64 * 1e-6 * 48000.0 - ticks as f64;
                self.jitter += (transit.abs() - self.jitter) / 16.0;
                let needed = ((self.jitter * 2.0 / 960.0).round() as usize).min(4);
                if delta == 1 && needed < self.extra && transit.abs() < 480.0 {
                    self.stable += 1;
                    if self.stable == 50 {
                        self.extra -= 1;
                        self.stable = 0;
                    }
                } else {
                    self.stable = 0;
                    self.extra = self.extra.max(needed);
                }
            }
        }
        self.last = Some((seq, stamp, now_us));
        self.insert(seq, payload, now_us);
    }
    fn insert(&mut self, seq: u16, payload: &[u8], now_us: u64) {
        if payload.is_empty() || payload.len() > 4096 {
            return;
        }
        let limit = 12 + self.extra as u16;
        let mut base = *self.next.get_or_insert(seq);
        let gap = seq.wrapping_sub(base);
        if gap >= 32768 {
            if self.started || base.wrapping_sub(seq) >= limit {
                return;
            }
            base = seq;
        } else if gap >= limit {
            base = seq.wrapping_sub(limit - 1);
            if gap >= 24 {
                base = seq;
                self.started = false;
                self.due_us = None;
            }
        }
        self.next = Some(base);
        self.packets.retain(|(n, _)| n.wrapping_sub(base) < limit);
        if let Err(i) = self
            .packets
            .binary_search_by_key(&seq.wrapping_sub(base), |(n, _)| n.wrapping_sub(base))
        {
            self.packets.insert(i, (seq, payload.to_vec()));
        }
        if self.due_us.is_none() {
            self.buffering = true;
            self.due_us = Some(now_us + (40 + 20 * self.extra as u64) * 1000);
        }
    }
    fn pull_action(&mut self, now_us: u64) -> PullAction {
        let Some(deadline) = self.due_us else {
            return PullAction::Wait;
        };
        if self.packets.is_empty() {
            if now_us >= deadline {
                self.stable = 0;
                self.extra = (self.extra + 1).min(4);
                self.due_us = None;
            }
            return PullAction::Wait;
        }
        if now_us < deadline && (!self.buffering || self.packets.len() < 2 + self.extra) {
            return PullAction::Wait;
        }
        let anchor = if self.buffering {
            now_us
        } else {
            let floor = now_us.saturating_sub(40_000);
            deadline.max(floor)
        };
        self.started = true;
        self.buffering = false;
        if self.packets.len() > 4 {
            self.extra = self.extra.saturating_sub(1);
        }
        let Some(seq) = self.next else {
            return PullAction::Wait;
        };
        let distance = self.packets[0].0.wrapping_sub(seq);
        self.next = Some(seq.wrapping_add(1));
        self.pending_anchor_us = Some(anchor);
        let default_n = self.frame_samples.unwrap_or(960);
        self.due_us = Some(anchor + default_n as u64 * 1_000_000 / 48_000);
        if distance == 0 {
            self.packets.remove(0);
            self.last_pull_exact = true;
            PullAction::Decode
        } else if distance == 1 {
            self.last_pull_exact = false;
            PullAction::Fec
        } else {
            self.last_pull_exact = false;
            PullAction::Plc
        }
    }
    fn commit_decoded(&mut self, samples: usize) {
        if self.last_pull_exact && samples > 0 {
            self.frame_samples = Some(samples);
        }
        if let Some(anchor) = self.pending_anchor_us {
            let step = if samples == 0 {
                20_000
            } else {
                samples as u64 * 1_000_000 / 48_000
            };
            self.due_us = Some(anchor + step);
        }
    }
}

fn main() {
    let frames = 300usize;
    let delay = 2880usize;
    let mut far = vec![0i16; 40000];
    let mut z = [0f32; 4];
    let mut echo = Echo::default();
    let mut jb = JitterBuffer::default();
    let mut seed = 17u32;
    let mut lock = None;
    let mut relocks = 0usize;
    let mut a = 0.0f64;
    let mut b = 0.0f64;
    let mut sample_sum = 0i64;
    let now_us = 1_000_000u64;
    let dummy = [0xF8u8, 0xFF, 0xFE];
    let mut jb_decode = 0usize;
    let mut jb_fec = 0usize;
    let mut jb_plc = 0usize;
    let mut frame = [0i16; 960];
    let mut rendered = [0i16; 960];

    for f in 0..frames {
        let base_t = now_us + f as u64 * 20_000;
        if f % 10 != 5 {
            let jitter_us = ((f as i64 % 3) - 1) * 4_000;
            jb.receive(f as u16, (f * 960) as u32, &dummy, (base_t as i64 + jitter_us) as u64);
        }
        match jb.pull_action(base_t) {
            PullAction::Decode => {
                jb_decode += 1;
                jb.commit_decoded(960);
            }
            PullAction::Fec => {
                jb_fec += 1;
                jb.commit_decoded(960);
            }
            PullAction::Plc => {
                jb_plc += 1;
                jb.commit_decoded(960);
            }
            PullAction::Wait => {}
        }

        let base = far.len();
        for j in 0..960 {
            let i = base + j;
            seed = seed.wrapping_mul(1664525).wrapping_add(1013904223);
            let n1 = (seed as i32 as f32) / 2147483648.0;
            let mut x = n1 * 18000.0;
            for s in &mut z {
                *s += 0.38 * (x - *s);
                x = *s;
            }
            let sample_f = x * (0.7 + 0.3 * (i as f64 * 0.0007).sin() as f32);
            let sample_i16 = sample_f as i16;
            far.push(sample_i16);
            rendered[j] = sample_i16;
            let t = i - delay;
            let echo_v = (0.4 * far[t] as f32
                + 0.12 * far[t - 291] as f32
                - 0.08 * far[t - 921] as f32
                + 0.05 * far[t - 5292] as f32)
                .clamp(-32767.0, 32767.0);
            frame[j] = echo_v as i16;
            if f + 40 >= frames {
                a += (echo_v as f64) * (echo_v as f64);
            }
        }
        echo.reference(&rendered, now_us);
        echo.process(&mut frame, now_us);
        if echo.delay != lock {
            if lock.is_some() {
                relocks += 1;
            }
            lock = echo.delay;
        }
        if f + 40 >= frames {
            for &s in &frame {
                b += (s as f64) * (s as f64);
                sample_sum += s as i64;
            }
        }
    }
    let lock_i = lock.map_or(-1, |d| d as i32);
    let erle_tenths = (10.0 * (a / b).log10() * 10.0 + 0.5).floor() as i32;
    let conv = usize::from(echo.converged);
    println!("frames={} delay={} relocks={} converged={}", frames, lock_i, relocks, conv);
    println!("erle_tenths_db={}", erle_tenths);
    println!("tail_sum={}", sample_sum);
    println!("jb decode={} fec={} plc={} extra={}", jb_decode, jb_fec, jb_plc, jb.extra);
}
