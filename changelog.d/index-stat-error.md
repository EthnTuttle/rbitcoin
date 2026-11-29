Fixed

- **A filter or tweak index whose files cannot be checked is kept.** On
  open, a block-filter or silent-payment tweak index is started again only
  when its files are confirmed missing. Any other error while checking
  `meta` or the index directories (an I/O error, a permission error, a
  symlink loop) now stops the open with that error, and nothing is deleted.
  Before, that error was read as a missing index and every stored row was
  removed.
