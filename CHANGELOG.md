# Changelog

## [0.8.2](https://github.com/hasirciogluhq/xl-web/compare/v0.8.1...v0.8.2) (2026-12-29)


### Bug Fixes

* **ci:** publish release tags to the package index ([3e0b666](https://github.com/hasirciogluhq/xl-web/commit/3e0b66656c6c3c2ae2849085f614030eb10efd5c))

## [0.8.1](https://github.com/hasirciogluhq/xl-web/compare/v0.8.0...v0.8.1) (2026-12-29)


### Bug Fixes

* use xl-fiber v0.8.1, xl-http v0.6.1 and xl-ws v0.3.1 ([#16](https://github.com/hasirciogluhq/xl-web/issues/16)) ([b0ac512](https://github.com/hasirciogluhq/xl-web/commit/b0ac5123a8a19c10dfeec68ddae0d547827fdb7d))

## [0.8.0](https://github.com/hasirciogluhq/xl-web/compare/v0.7.0...v0.8.0) (2026-12-26)


### Features

* **server:** park idle HTTP/1.1 connections without a fiber ([abeb19d](https://github.com/hasirciogluhq/xl-web/commit/abeb19dce0e94b1830c107582e27fe8f0e68e421))

## [0.7.0](https://github.com/hasirciogluhq/xl-web/compare/v0.6.0...v0.7.0) (2026-12-26)


### Features

* **websocket:** serve WebSocket over HTTP/2, on xl-ws v0.2.0 ([5179c4d](https://github.com/hasirciogluhq/xl-web/commit/5179c4de009fd336cb8233acd46de62611faf389))


### Bug Fixes

* **websocket:** bound the time of one message ([e1fd060](https://github.com/hasirciogluhq/xl-web/commit/e1fd06051c4c4bff3d3a658a8db061f8bc1ab6a5))


### Performance

* **server:** skip the clock while a connection is idle ([5350a5e](https://github.com/hasirciogluhq/xl-web/commit/5350a5e03b028dfbfd7f911fc70a470175f9c6c3))

## [0.6.0](https://github.com/hasirciogluhq/xl-web/compare/v0.5.0...v0.6.0) (2026-12-26)


### Features

* Compress and Decompress middleware on xl-http content coding ([64fd83f](https://github.com/hasirciogluhq/xl-web/commit/64fd83f65c95cef04630dbccec6451f41972248a))

## [0.5.0](https://github.com/hasirciogluhq/xl-web/compare/v0.4.0...v0.5.0) (2026-12-26)


### ⚠ BREAKING CHANGES

* the compress and Decompress middleware are removed.
* Request and Response no longer hold std types. Response headers are xl-http headers, read with header(name). Server.timeoutMs and Server.maxBody moved to Server.limits, and maxConnections is now the total of all threads. An encoded slash stays in the path as %2F. A request body is read with body, read or multipart.

### Features

* drop compress and Decompress, use xl-http v0.3.0 ([8821047](https://github.com/hasirciogluhq/xl-web/commit/8821047c1b303ecb30e5a06d70d09bf541770790))
* serve HTTP/2, by ALPN h2 and by prior knowledge ([898bbd7](https://github.com/hasirciogluhq/xl-web/commit/898bbd7e9ca7ac43ae6b5040c4b41314d8e8e0b5))
* serve on xl-http and xl-fiber, with TLS, limits and timeouts ([2cdd162](https://github.com/hasirciogluhq/xl-web/commit/2cdd162ce69cc37c3ad796d5d34c0577ca3ed0df))
* WebSocket routes on xl-ws ([2fd4750](https://github.com/hasirciogluhq/xl-web/commit/2fd4750d3efd67ff648216f0e527e9d319f8b674))

## [0.4.0](https://github.com/hasirciogluhq/xl-web/compare/v0.3.0...v0.4.0) (2026-12-26)


### Features

* Server.maxBody and Decompress for gzip request bodies ([#10](https://github.com/hasirciogluhq/xl-web/issues/10)) ([3c52bc2](https://github.com/hasirciogluhq/xl-web/commit/3c52bc27021d48073142543ab533e9fb93754ca4))

## [0.3.0](https://github.com/hasirciogluhq/xl-web/compare/v0.2.0...v0.3.0) (2026-12-25)


### Features

* stop on Ctrl+C and SIGTERM ([#7](https://github.com/hasirciogluhq/xl-web/issues/7)) ([4cf7254](https://github.com/hasirciogluhq/xl-web/commit/4cf7254e59a3eebec7624d2a0658744d2ca5a30b))

## [0.2.0](https://github.com/hasirciogluhq/xl-web/compare/v0.1.1...v0.2.0) (2026-12-25)


### Features

* stream static files, bound RateLimit and make stop safe ([#5](https://github.com/hasirciogluhq/xl-web/issues/5)) ([a09f0e5](https://github.com/hasirciogluhq/xl-web/commit/a09f0e523eafe9bc5df3ba9c7da71647c6d40c49))

## [0.1.1](https://github.com/hasirciogluhq/xl-web/compare/v0.1.0...v0.1.1) (2026-12-25)


### Bug Fixes

* keep the sources in src/ ([#3](https://github.com/hasirciogluhq/xl-web/issues/3)) ([d768747](https://github.com/hasirciogluhq/xl-web/commit/d7687479cdc7f757790948a3b3ec6213fed2db8d))

## 0.1.0 (2026-12-25)


### Features

* **json:** typed JSON with the [@jsonable](https://github.com/jsonable) attribute ([de490a9](https://github.com/hasirciogluhq/xl-web/commit/de490a951d33349b3524b6e8e03a9ff3c444b6d1))
* **middleware:** log, recover, CORS, timeout, limits, gzip and static files ([9610512](https://github.com/hasirciogluhq/xl-web/commit/96105128706f48af1016ffd59ec56314513dc5e5))
* **router:** routes, groups, requests, responses and problems ([7043526](https://github.com/hasirciogluhq/xl-web/commit/704352688db8c0db99d5e7fb9853b036e2aad6e8))
* **server:** serve on every CPU, with examples and a README ([2eb99f9](https://github.com/hasirciogluhq/xl-web/commit/2eb99f9be4d1ad2b78f5a6d8a7290af56a40b620))
