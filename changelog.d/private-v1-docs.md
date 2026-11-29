Fixed
- **Neutrino docs name the private v1 listener.** The public P2P listener
  stays BIP324. `--net-permission-bind v1@` is a separate bind on its own
  port, loopback or a private address, and it is not advertised. Neutrino
  can use that bind. It still cannot use the public listener.
