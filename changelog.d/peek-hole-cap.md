Changed

- **Body peeks fill a smaller hole.** Pin and txout reads merge a hole of at
  most 4 KiB, or 64 KiB when `--datadir-hdd` is on, and still stop at a
  256 KiB span. Spend-slot peeks merge only when the slots share a page or
  straddle two.
