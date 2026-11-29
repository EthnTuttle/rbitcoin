Fixed

- **Electrum `get_balance` and `listunspent` answer across a block
  connect.** A tip move during the read made it answer "chain view moved",
  and a retry after a disconnect or reorg reused the settle sample taken
  before the first pin, so it was refused again. A read a tip move refused
  now runs once more, sampling the settle generation again before it pins,
  and answers at the tip the move left (#2160).
