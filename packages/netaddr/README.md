# netaddr

Pure Pion IP addresses, normalized CIDR prefixes, numeric socket endpoints, and a dual-stack longest-prefix table. The package uses no host I/O and builds for native and Wasm32.

- `Ipv4Addr` and `Ipv6Addr` store network-order bits. `IpAddr` preserves the address family, including IPv4-mapped IPv6.
- `IpPrefix::parse` and `IpPrefix::new` validate the prefix length and mask host bits. IPv4 and IPv6 have independent prefix spaces, including independent default routes.
- `SocketAddr::parse` accepts numeric IPv4 sockets and bracketed IPv6 sockets with ports from 0 to 65535. Interface zones belong to the host and are outside the address representation.
- `LpmTrie[V]` stores one value per prefix. Insertion replaces an existing value, removal prunes unused branches, and lookup returns the most specific match. The trie uses at most 32 branches for IPv4 and 128 for IPv6.

The CIDR masking and containment functions support `pionc extract-lean`. The tests include Go net/netip address, CIDR, and socket vectors. Run the comparison with `sh scripts/bench_network.sh` from the repository root.
