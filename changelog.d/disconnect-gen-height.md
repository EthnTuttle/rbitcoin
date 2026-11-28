Fixed

- **A stage that polls for a disconnect no longer mixes up two of them.**
  The generation and height of the latest disconnect are now one word.
  Before, a stage that read the generation just before the next disconnect
  took the newer height for the older disconnect, reported it twice, and
  never saw the older height. Load and the write thread drop in-flight
  blocks from the reported height up, so the lost height mattered when the
  chain reconnected higher between the two disconnects: the disconnected
  blocks between the two heights stayed in flight. Several disconnects
  between two polls still report only the latest height (#2113).
