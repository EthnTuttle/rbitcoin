Fixed

- **The operator schema table names schema 31.** It said this binary opens
  meta 30 and rewrites older meta to 30. Open rewrites 22–30 to 31, and a
  30 binary then refuses the directory. `SCHEMA.md` open steps that still
  named 30 as the final stamp now name 31.
