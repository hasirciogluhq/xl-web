# xl-web — notes for Claude

## What this repo is
- A web framework for xlang on `xl-fiber` (sockets, fibers, TLS), `xl-http` (HTTP messages and connections) and `xl-ws`. The package root is `src/`, `src/index.xl` its entry. No `@entry` outside `examples/`, `bench/` and `test/`.
- HTTP parsing and writing belong to `xl-http`, sockets and fibers to `xl-fiber`, WebSocket framing to `xl-ws`; do not repeat them here. Database drivers are packages of their own.
- `std/http` and `std/tls` MUST NOT be imported.

## Rules
- Repo content is English. User chat is Turkish.
- Modern, compact xlang; the README tables match the files in the same change.
- **Never add `Co-Authored-By` trailers or any AI attribution** to commits, PRs or files.
- Conventional Commits, signed off (`git commit -s`). release-please sets `version.xl`, `CHANGELOG.md`, the manifest and the tags.
- A claim in `docs/security.md` MUST name a test that proves it.
- A limit, bounds check or validation MUST NOT be dropped for speed.

## Tests
- `test/run.sh` with `xl` on PATH (what CI runs), or `xl test`. The tests and examples import the package by its `name` of `xlang.toml`, never as `../index`: two names make every module exist twice.
- `bench/server.xl` and `bench/load.xl` measure requests per second and latency.

## Traps
- A field that needs drop is set in `init`: assigning it on a zeroed object drops the zero value, and a zero `TcpStream` closes descriptor 0.
- A fiber that was cancelled cannot wait again: the close of a WebSocket at shutdown runs on a new task (`websocket.xl`).

## Workarounds for xlc rc.19
- A generic function of another module fails to compile (E0404, E0706) unless the caller imports the types of its signature: the `FiberContext` imports in `middleware.xl` and `files.xl`. Fixed in rc.20.
- `local r := f()` where `f` panics drops the unset `r`: `callHandler` and `callLayer` return the call directly, so that `recover` works.
- A capturing closure called through a pointer as an argument of an overloaded function is E0403: the two functions copy it to a local first, so a handler object must own nothing that is dropped.
