Fixed

- **A corrupt saved mempool no longer stops the node from starting.** A
  persisted record whose witness item count ran past its bytes sized an
  allocation from that count and aborted startup with a capacity overflow.
  Input, output and witness counts are now checked against the bytes left
  in the record (this replaces the fixed 100,000 input and output cap). An
  upgrade from an older mempool file no longer overflows on a slot whose
  offset is near `u64::MAX`, and a `meta` slot capacity above the growth
  limit no longer sizes a new slot table. Either way the files are moved to
  `torn-*`, the node logs it, and it starts with an empty pool (#2116).
