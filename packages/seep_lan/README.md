# `seep_lan`

Local discovery and dial planning for [`seep`](../seep) peers, as pure state machines: no sockets, clock, randomness or `World`, native and Wasm32. The host owns the sockets and passes time in milliseconds.

## DNS-SD descriptors

`LanAdvert` describes `_seep._tcp` (a peer) and `_seep-relay._tcp` (a relay on the local network).

| TXT | Value | Present |
|---|---|---|
| `t` | 16 random bytes, hex | always |
| `a` | 4-byte application tag, hex (`lan_app_tag`) | always |
| `k` | `1` when the relay needs an access key, else `0` | `_seep-relay._tcp`; absent reads as `0` |

The port is the one of the SRV record. There is no field for a fingerprint, group id, address or name, nor for whether a peer is pairing or syncing, and a record with any other field is rejected. Call `check_advert_privacy` with the values about to be registered: it also catches an instance label that is not the handle and a handle cut from a stable identifier. Replace the handle regularly. The SRV host name belongs to the platform.

## UDP beacons

Networks that filter mDNS often still pass a plain UDP broadcast. Every beacon is 128 bytes.

| Mode | Protection | Seen by others |
|---|---|---|
| `GroupPeer` | XChaCha20-Poly1305, key derived from the group's epoch key | random bytes |
| `InviteDirect` | the same, key derived from the invitation secret | random bytes |
| `PublicNearby`, `LanRelay` | none, filtered by application tag | handle, name, port, key flag |

```pion
let beacon = seep_lan::LanBeacon::new(seep_lan::BeaconConfig::default(), random32)?
beacon.set_roles([seep_lan::BeaconRole::Group(role)])?
beacon.probe(now)                                  // three probes in 1.5 s, then silence
beacon.handle_datagram(now, source, source_port, bytes)
beacon.handle_timeout(now)                         // at beacon.poll_timeout()
while beacon.poll_transmit() is Some(out) { ... }  // Broadcast or Unicast
while beacon.poll_event() is Some(event) { ... }   // Found / Lost
```

- An idle device sends nothing. Answers are unicast, throttled per address, and as long as the probe.
- An address is reported only after it returned the nonce of a frame of ours within five seconds. A probed device asks back in its answer, so both sides learn each other from one probe, and recorded traffic discovers nothing.
- At most 1024 frames wait for an answer. At that limit a probe is not sent.
- Public frames are forgeable by anyone on the network. They suggest an address; pairing or TLS decides who is there.
- Sources outside private, link-local and unique-local ranges are ignored unless listed in `extra_sources`.
- `select_lan_interfaces` skips loopback, tunnel, cellular, container and virtual machine interfaces by name; overrides win.

## Dial planner

`DialPlanner` tries five tiers in a fixed order: direct LAN peer, discovered LAN relay, application candidate, default public relay, custom relay.

- A tier without candidates is skipped. When its last candidate fails the next tier starts at once; otherwise the next one joins after `grace_ms` (2 s) and earlier attempts go on.
- `relay_connected` only starts the authentication deadline. `peer_authenticated` alone wins and cancels the rest. A relay that connects and then goes nowhere fails after `auth_timeout_ms`, so a fake one on the network cannot absorb the fallback.
- An endpoint removed during its attempt is not dialed again once that attempt ends. Finding it again keeps it.
- `custom_exclusive` never uses the default public relay.
- `network_changed` drops LAN endpoints and their attempts and starts over from the top.
- After `Exhausted`, the host decides when to call `start` again. When waiting for a peer that is not online yet, do so with a backoff.
