Fixed

- **Electrum `get_balance` and `listunspent` answer across a block
  connect, disconnect or reorg.** A tip move during the read made it
  answer "chain view moved", and after a disconnect or reorg the read
  first pinned again on the settle sample taken before its first pin, which
  was refused too. A read the settle check refuses now stops at once,
  samples the settle generation again, pins once more and answers at the
  tip the move left (#2160). `rbitcoin_api_settle_refused_total` counts the
  refused attempt, and the give-up WARN no longer says the read answered
  "chain view moved".
