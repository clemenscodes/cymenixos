# Monero

- `generate-monero-wallet` creates a wallet.
- Mining uses the governor `performance` for full clock speeds, huge pages for RandomX on every
  thread, and access to the MSR registers, which raises the hash rate on Ryzen considerably.
- xmrig has `cap_ipc_lock` for huge pages, `cap_sys_nice` for its priority and `cap_sys_rawio` for
  the MSR registers. The overlay `overlays/xmrig.nix` builds it for the processor of the machine.
- The restore height is always set, so a wallet never scans the chain from its beginning.
