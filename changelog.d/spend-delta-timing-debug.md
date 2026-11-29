Changed

- **Spend-delta checkpoint timing stays at DEBUG.** The detailed
  `store: spend delta gen=… timing …` line is no longer promoted to INFO
  when a checkpoint is slow. The compact checkpoint summary stays at INFO.
