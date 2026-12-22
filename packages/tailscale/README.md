# tailscale

A Sans-IO Tailscale client core for native and Wasm32 Pion applications.
It provides TS2021 control, DERP relay framing, Disco path selection, NetMap
updates, WireGuard routing and filtering, MagicDNS, and Taildrop PeerAPI
framing. The host supplies entropy and clocks and owns sockets, TLS,
DNS resolution, and storage.

- Feed connection results and bytes to `ControlClient` and execute its
  `ControlAction` values. Host identification defaults to
  `pion-tailscale` and `pion`. Pass `version=ClientVersion::{ ... }`
  to set your own registration and map request metadata.
- Apply authenticated NetMaps to `Engine` and drain `take_effects()` after
  input or timer events. Pass monotonic milliseconds and set the Unix
  offset separately. The firewall defaults to 8192 flows. Hosts with a
  smaller budget can pass `max_flows=4096` to `Engine::new`.
- Use `tailnet_admission` to export the current authorized prefixes and DNS
  names. The host owns the admission lifecycle and must stop exporting
  those values and revoke the engine when authorization ends.
- PeerAPI uses port 39517. Pass `TaildropLimits` to
  `parse_peerapi_request` to bound declared body sizes. Apply the same
  limits to streamed bodies, storage reservations, and deadlines in the
  host. `TaildropLimits::default(mobile=true)` gives the mobile profile.

The protocol code and deterministic tests were extracted from
`tern_tailscale` at `36f7711cfc696f81bb9ef1ad35c5ae08ea436cf0` with
permission to redistribute under MIT.
