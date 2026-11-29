Fixed

- **Confirm asks a second peer to extend the unproven lead, and says when
  it is still waiting.**
  Once the tip is three quarters of the way through the current 65,536-block
  lead, or the next block does not fit in the remaining byte lead, one other
  peer is asked for a
  checkpoint a full headers reply ahead. A full matching reply moves the
  lead forward by another 65,536 blocks. The header walk is not that reply.
  A restart under the floor asks for the header 2,000 below the first
  checkpoint when that header is still inside the lead. About every 30
  seconds while confirm is still held, the status line names the cap, the
  matched height, and the header height. It names the byte lead when that
  is what stopped confirm, and it names a refused clock or a missing anchor
  instead of calling the work finished.
