# build-speed: machine-wide Rust and Gradle build settings

Todo vyce, 2026-12-29. `./install.sh` sets everything up and is safe to rerun.

| File here | Installed as | What it does |
|---|---|---|
| `cargo-config.toml` | `~/.cargo/config.toml` (symlink) | routes every rustc through `rustc-sccache` |
| `rustc-sccache` | `~/.local/bin/rustc-sccache` (symlink) | sccache, minus the `CARGO_*` variables that stop shares sharing |
| `sccache-config` | `~/.config/sccache/config` (symlink) | cache in `~/.cache/sccache`, 20 GiB, oldest entries evicted |
| `sccache.service` | user unit (copy) | the cache server, inside `todoruns.slice` |
| `gradle.properties` | `~/.gradle/gradle.properties` (symlink) | build cache, 20 min idle daemons, 2 GB Kotlin daemon |

Also installed: `mold` (apt) and `cargo-nextest` (pinned release, in `~/.cargo/bin`).

## Everyday use
- Nothing to do: `cargo build/test/clippy` use the cache on their own.
- Hit rate: `sccache --show-stats`. Skip it once: `RUSTC_WRAPPER= cargo build`.
- `cargo nextest run` is a faster test runner. It skips doctests: run `cargo test --doc` for those.

## Measured (rent_vs_buy_fire, `cargo build --lib`, fresh target dir in a second checkout)
With and without the cache ran side by side on a busy machine (runs share 6 cores), so compare CPU first.

| Build | Without: wall / CPU | Warm cache: wall / CPU | Hits |
|---|---|---|---|
| native | 135 s / 157 s | 90 s / 85 s | 115 of 129 |
| wasm32 | 121 s / 139 s | 84 s / 81 s | 68 of 76 |

(The native CPU and hits columns with the cache are from a repeat run with a private server; it took 59 s.)

- The dashboards' `ledger_rs_wasm` module is byte-identical with and without the cache.
- What it can't help: edit-and-rebuild of project crates (cargo's own incremental builds do that), build scripts,
  proc macros, and crates that embed their build folder (serde and what depends on it).

### Incremental edit-and-rebuild (`rent_vs_buy_fire`, 12 alternating pairs)
Each round appended a function to `src/lib.rs` and rebuilt in two target dirs: old config (true `wrapper=None` via a
`CARGO_HOME` without `config.toml` outside `$HOME`, so both kept `.rustc_info.json`) vs `~/.cargo/config.toml`
(`rustc-sccache`), alternating which ran first.

| Rebuild | Old config: wall / CPU | With sccache: wall / CPU | Paired median (on - off) |
|---|---|---|---|
| native (`--bin scenario_batch`) | 4.29 s / 4.67 s | 4.60 s / 4.58 s | -0.05 s wall / -0.15 s CPU |
| wasm32 (`--lib`) | 3.82 s / 3.78 s | 3.70 s / 3.75 s | +0.14 s wall / 0.00 s CPU |
| no-op (`--bin scenario_batch`) | 0.14 s / 0.14 s | 0.14 s / 0.14 s | 0.00 s wall / 0.00 s CPU |

No measurable overhead. `sccache` immediately passes incremental and `bin`/`cdylib` compiles straight through to
`rustc` as non-cacheable (18 of 18 calls across 6 rounds), leaving Cargo's incremental cache intact.

Gradle, `wear/dense-face`, recompiling all Kotlin with the build cache off, old then new project settings: 73 s to
53 s, then 33 s to 29 s with warmer daemons. Only two pairs on a busy machine, so the direction is solid, the size isn't.

## Linker: left on rustc's default
Rust has linked x86_64 Linux with its bundled lld since 1.90, so nothing here was using slow GNU ld. Median of 5
links of `scenario_batch` (dev): GNU ld 6.0 s, lld 0.91 s, mold 0.70 s. For 0.2 s, mold isn't worth a flag that
rebuilds everything and changes `RUSTFLAGS`, which is in rent_vs_buy_fire's engine-cache key.

## Gotchas
- `~/.gradle/gradle.properties` overrides every project's file. Keep per-project choices (heap, workers,
  parallel) out of it.
- `kotlin.daemon.jvm.options=` in a `gradle.properties` does nothing; the name that works there is
  `kotlin.daemon.jvmargs` (https://kotlinlang.org/docs/gradle-compilation-and-caches.html).
- The server must not be auto-started by cargo: it would live in that Claude run's cgroup and die with it. The unit
  evicts such a stray when it starts.
- `RUSTC_WRAPPER= cargo build` (empty string) disables Cargo's `.rustc_info.json` cache because Cargo fails to stat
  `""`, adding ~55 ms per invocation to re-probe `rustc`. Harmless for a one-off skip; don't use it as a
  no-wrapper baseline in benchmarks.
