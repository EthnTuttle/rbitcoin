Fixed

- **Confirm says when the unproven header lead is holding the tip.**
  On a fresh sync the tip can sit at height 65536 while headers are still
  under minimum chain work. About every 30 seconds the status line names
  that cap, the matched height, the header height, and how much of the
  minimum work the walk has.
