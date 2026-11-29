Fixed

- **Confirm asks a second peer to extend the unproven lead, and says when
  it is still waiting.**
  Once the tip is three quarters of the way through the current 65,536-block
  lead, one other peer is asked for the checkpoint at the cap. A full
  matching reply moves the lead forward by another 65,536 blocks. The
  header walk is not that reply. About every 30 seconds while confirm is
  still on the cap, the status line names the cap, the matched height, the
  header height, and how much of the minimum work the walk has.
