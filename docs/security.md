# Security

What xl-web defends against, how, and the test that shows it. A line is here only when a test proves it. The attacks follow
published advisories of other web servers and frameworks; the reference says which kind.

## Slow and greedy clients

| Attack | Defence | Test |
|---|---|---|
| A head or body sent very slowly, or not at all (Slowloris, CVE-2007-6750; bypass across requests, CVE-2019-5737) | One time budget for each head and each body, started again per request; 408 or close | `limits`: silent, dripping and idle clients |
| A client that does not read the response | A deadline for each 64 KiB written | `limits`: a client that does not read |
| A TLS handshake that never ends | `handshakeTimeoutMs`, on the connection's own fiber | `tls`: HTTPS, ALPN and unfinished handshakes |
| Huge or endless head, too many fields, body over the limit, also in chunks | `maxHead`, `maxHeaders`, `maxBody`; 431 and 413, without `100 Continue` | `limits`: head, header count and body limits |
| More connections than the server can hold | `maxConnections`; the rest wait in the queue of the socket | `limits`: more clients than connections |
| A request that never ends holds the shutdown | `graceMs`, then cancelled | `limits`: stop has a deadline |
| HTTP/2 streams opened and reset at once (rapid reset, CVE-2023-44487) | Resets are counted, those of refused streams too, and the connection ends; no more than `maxStreams` handlers | `http2`: reset and header floods; streams beside each other, resets and shutdown |
| Decompression bomb in a request body | Bodies are decoded only with `Decompress`, up to the body limit of the route, coded and decoded (413) | `compression`: decompression bombs stop at the limit |
| Lengths that give a secret away (BREACH) | Off unless `Compress` is used; `Cache-Control: no-transform` leaves a response as it is. Keeping secrets out of compressed responses is the program's job | `compression`: what must not be coded is left alone |
| A big HTTP/2 header list | `maxHead` for its size, `maxHeaders` for its fields (431) | `http2`: reset and header floods |
| A WebSocket peer that is gone | Ping after `heartbeatMs`, closed after as long again | `websocket`: upgrades and WebSocket over sockets |
| A WebSocket message sent byte by byte, within the heartbeat | `messageTimeoutMs` for one message, then close 1008 | `websocket`: a message that is sent too slowly |
| Many idle connections that fill memory | Idle HTTP/1.1 connections are parked without a fiber; they count against `maxConnections`, end after `idleTimeoutMs` and on `stop` | `park`: both tests |
| A request hidden in a body nobody read, taken for the next one once the connection is parked (request smuggling) | A connection is parked only when the body was read to its end | `park`: both tests |

## Uploads

| Attack | Defence | Test |
|---|---|---|
| Very many parts (CVE-2023-24536) | 100 parts, then 413 | `multipart`: floods of parts and heads |
| Huge or endless part head (CVE-2023-45290) | 8 KiB, then 413 | `multipart`: floods of parts and heads |
| Fields kept in memory without bound (CVE-2024-47874) | The body limit of the route; streamed routes keep no parts | `multipart`: a streamed upload and its limit |
| A file name that leaves its directory or ends early at a NUL | Only the last segment, no drive, no control bytes | `multipart`: file names cannot leave their directory |
| Ambiguous or unfinished framing of parts | 400 | `multipart`: broken bodies |

## Routes and files

| Attack | Defence | Test |
|---|---|---|
| A guarded route reached by another spelling: percent encoding, case, doubled or trailing slashes, dot segments | Segments are compared decoded and exactly; middleware belongs to the route that matched | `security`: route bypass |
| An encoded slash that becomes a path separator | `%2F` never separates segments | `security`: route bypass |
| Double decoding (`%252e`) | Decoded once | `security`: double decoding |
| Path traversal in `Files` | No segment that starts with a dot, no `\`, `:` or control byte | `security`: path traversal |
| Open redirect from the request path | The server adds no redirect of its own | `security`: open redirect |

## Requests and responses

| Attack | Defence | Test |
|---|---|---|
| Request smuggling through ambiguous framing | xl-http refuses it and the connection ends | `security`: request smuggling |
| Response splitting through a header, redirect or cookie value (CVE-2023-29401 is of this family) | Line breaks are removed; a field name that is no token gives 500 | `security`: header injection |
| CORS that lets any origin use cookies | `Cors("*")` never allows credentials; listed origins are compared whole | `security`: CORS origins and credentials |
| A forged `X-Forwarded-For` to pass a rate limit | `remote()` is the address of the connection | `security`: forwarded addresses |
| Cross-site WebSocket hijacking, over HTTP/1.1 and HTTP/2 | By default `Origin` must match `Host` | `websocket`: a request that is not taken; WebSocket over HTTP/2 |
| A panic that takes the server down | 500, or the response is cut; the server goes on | `limits`: panics, pipelining and the client address |

## Not covered

- `redirect` sends the location it is given. A location made from client input can point anywhere.
- WebSocket compression is off unless a route turns it on. It costs about 400 KiB for a connection that has sent a
  compressed message, and its limits are those of xl-ws.
- There is no limit on connections or requests from one address besides `RateLimit`, which behind a proxy sees the proxy.