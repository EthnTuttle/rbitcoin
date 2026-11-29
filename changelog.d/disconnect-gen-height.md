Fixed

- **Every pipeline stage hears the lowest height a reorg disconnected.**
  Load and the write thread drop in-flight blocks from the disconnect height
  they are told up. Before, they were told only the latest disconnect, so
  a disconnect at 8, a reconnect, and a disconnect at 11 before their next
  poll left the first branch's blocks at 8 to 10 in flight. A stage that
  polled just as the next disconnect landed could also get the newer height
  twice and never the older one. A poll now reports the lowest height
  disconnected since that stage's last poll, from a short record kept with
  the disconnect count. A stage too far behind for the record drops
  everything in flight, as it does after a rejected wave (#2113).
