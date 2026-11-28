Changed

- **A finished scripthash append drops `scripthash.dirty` once that commit is synced.**
  Sorting and seeding do not mark the index. A stage that moves a body
  allocator and then fails holds the mark until a wipe. The commit syncs the
  payloads, every head word it wrote, the free-list links, and the alloc
  header that names those frees, finishes a seal it started, syncs the index
  directories, and then removes the mark. A crash before that leaves the
  mark, and a start with the index on refuses until the index is rebuilt.
  An unlink still leaves the mark until `flush`. A later append or seal does
  not clear it. `scripthash.include_hwm` still advances only after that flush.
