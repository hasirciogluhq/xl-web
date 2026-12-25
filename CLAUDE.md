# xl-web — notes for Claude

## What this repo is
- A web framework for xlang on `xl-fiber` and `std/http`. The package root is `src/`, `src/index.xl` its entry. No `@entry` outside `examples/` and `test/`.
- HTTP parsing and writing belong to `std/http`, connections and threads to `xl-fiber`; do not repeat them here. Database drivers and WebSocket are packages of their own.

## Rules
- Repo content is English. User chat is Turkish.
- Modern, compact xlang; the README tables match the files in the same change.
- **Never add `Co-Authored-By` trailers or any AI attribution** to commits, PRs or files.
- Conventional Commits, signed off (`git commit -s`). release-please sets `version.xl`, `CHANGELOG.md`, the manifest and the tags.
- `toolchain.env` and `xlang.toml` name the same xl-fiber and xl-signal.

## Tests
- `test/run.sh <xlc> <xl-std/src> <xl-fiber> <xl-color> <xl-signal>`, all as absolute paths: a relative path to this repository makes every module exist twice.

## Workarounds for xlc rc.19
- A generic function of another module fails to compile (E0404, E0706) unless the caller imports the types of its signature: the `FiberContext` imports in `middleware.xl` and `files.xl`. Fixed in rc.20.
- `local r := f()` where `f` panics drops the unset `r`: `callHandler` and `callLayer` return the call directly, so that `recover` works.
- A capturing closure called through a pointer as an argument of an overloaded function is E0403: the two functions copy it to a local first, so a handler object must own nothing that is dropped.
