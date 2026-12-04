# carbide-rules

Rules for the Carbide-x64 project.

## Layout contract

See **[LAYOUT.md](LAYOUT.md)**

prefix = FHS (`bin`, `lib`, `include`, `share`, `etc`)

user data = `{root}/home/<user>/`

launch env = `HOME` / `PATH` / `MANPATH` / `XDG_*`

Keep `carbide/installer/TZ.md` in sync when that file is updated.
