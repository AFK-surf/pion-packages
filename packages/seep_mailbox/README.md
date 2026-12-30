# `seep_mailbox`

Bounded store-and-forward mailbox for sealed [`seep`](../seep) objects: the server's shelf, the HTTP wire format and a client that implements `seep::BlindStore`. No sockets, clock or `World`; native and Wasm32. The server sees opaque names and ciphertext.

## Wire format

| Request | Answers |
|---|---|
| `PUT /v1/mailbox/<ns>/<key>` | `201` created, `409` exists |
| `GET /v1/mailbox/<ns>/<key>` | `200` body, `404` |
| `GET /v1/mailbox/<ns>?prefix=&cursor=&limit=` | `200` `{"names":[…],"next":null}` in byte order; `next` is an opaque cursor |

Refusals: `400` malformed, `413` too large, `403` stale timestamp, bad signature or foreign write key, `507` storage full. They are checked in that order, `409` before `507`. Other methods, and `PUT` without a key, get `405`. Every response carries `Cache-Control: no-store`.

- `ns`: 64 lowercase hex digits. `key`: 1–256 bytes, segments of `[A-Za-z0-9._-]` joined by `/`, none empty, `.` or `..`. The key is percent-decoded once, so `a%2Fb` is `a/b`; signatures cover the decoded key.
- `limit`: an integer, clamped to 1–256, default 256.
- `X-Seep-Write-Pub` (64 hex), `X-Seep-Write-Sig` (128 hex), `X-Seep-Timestamp` (decimal milliseconds, within 15 minutes of the server clock).
- The Ed25519 signature covers `"seep/4/mailbox-put" 0 ns 0 key 0 sha256_hex(body) 0 timestamp`, where `0` is a zero byte.

Test vector (`mailbox_test.pion`; `bench/ref.mjs` computes it with WebCrypto):

```text
ns         0101010101010101010101010101010101010101010101010101010101010101
key        frames/001.bin
body       0001feff
timestamp  1767225600000
seed       9d61b19deffd5a60ba844af492ec2cc444449c5697b326919703bac031cae7f6
write_pub  cda9d2503fd8175d8657d6e4a35704a880e63cdff81d182ee14fd5d4842fa947
signature  9a187b77e2725adcf14e464a8ce512159eda468619a9255fcdf91a0f37bf91da
           1a5db9a77aaac462f4857b88b650c4745f966a4cfa3dd026cf4151f68e5ebb02
```

## Shelf

`MailboxShelf` keeps objects in memory. `handle` serves a parsed request; `put`, `get` and `list` are the same operations without HTTP.

- The first write binds the namespace to its write key until the namespace expires. Objects are never replaced, and clients cannot delete.
- One object holds at most 4,198,400 bytes. A namespace holds 16 MiB (2–16) and drops its oldest writes first; it expires whole 30 days (7–30) after its last write. An empty body counts as one byte. An object larger than the namespace quota gets `507`.
- Over the global limit the longest idle namespaces go. A write that would not fit even then gets `507` and evicts nothing.
- Object and namespace counts are bounded too, because names and bookkeeping cost memory too.
- A host with its own disk mirrors created objects and the returned evictions, and calls `restore` per namespace at startup.

Anyone can open a namespace, so a public server also needs rate limits.

## Client

```pion
let keys = seep_mailbox::MailboxKeys::for_epoch(epoch_keys, group_id)?
let store = seep_mailbox::MailboxStore::new(keys, exchange, now_ms)   // a seep::BlindStore
```

The namespace derives from the epoch's read key, the signing key from its read-write secret, so read-only members can list and fetch but not write. `delete` succeeds without effect, because quotas and expiry retire objects; `can_delete()` is `false`, so collectors do not run on a mailbox. `exists` fetches the object: the wire format has no cheaper lookup.
