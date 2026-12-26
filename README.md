# xl-web

A web framework for [xlang](https://github.com/hasirciogluhq/xlang): router, middleware, typed JSON and a server that uses every
CPU, with TLS. It runs on the fibers of [xl-fiber](https://github.com/hasirciogluhq/xl-fiber), so a handler that waits is written
like one that blocks, and speaks HTTP with [xl-http](https://github.com/hasirciogluhq/xl-http).

```xl
from "std" import format
from "github.com/hasirciogluhq/xl-web" import Router, Request, serve

@entry fn main() -> i32 {
    local app := Router()
    app.get("/", |req: *Request| "hello\n")
    app.get("/hello/:name", |req: *Request| format("hello {}\n", req.param("name")))
    return serve(&app, 8080)
}
```

`examples/todos.xl` is a whole JSON API; `examples/clock.xl` has server-sent events and static files.

## Install

```sh
xl pkg install github.com/hasirciogluhq/xl-web
```

It needs xlc v1.0.0-rc.22 and xl-std v1.13.0, or newer.

## Routes

`get`, `post`, `put`, `patch`, `delete` and `route(method, path, handler)` add a route. A path has fixed segments, `:name` for one
segment and a last `*name` for the rest. A fixed segment wins over `:name`, and `:name` over `*name`, whatever the order of the
calls. HEAD is answered by the GET route, OPTIONS with the methods of the path, a wrong method with 405, an unknown path with 404 or
by `app.missing(handler)`.

A handler is a function, a closure or an object with `fn ()(self, req: *Request)`. It returns one of:

- `String` or `str`: 200, `text/plain`
- `Response`: from `text`, `html`, `json`, `bytes`, `empty`, `redirect`, `stream` or `events`, or built by hand
- `Problem`: from `problem(status, detail)`, sent as JSON ([RFC 9457](https://www.rfc-editor.org/rfc/rfc9457))
- `Result<Response, Problem>` or `Result<String, Problem>`: with it `?` ends a handler early

```xl
app.post("/users", |req: *Request| -> Result<Response, Problem> {
    local user := req.json<NewUser>()?          // 415, 400 or 422 when it does not fit
    return Result.Ok(json(&user, 201))
})
```

`Request` has `method`, `path`, `param`, `int`, `query`, `queryInt`, `header`, `cookie`, `form`, `parts`, `bearer`, `basic`,
`body`, `json<T>`, `remote`, `fiber`, and `set` / `get<T>` for what middleware leaves for the handler. `path` is percent-decoded
once; an encoded slash stays `%2F` and never separates segments, while `param` decodes it. `remote` is the address of the other end
of the connection; `X-Forwarded-For` is not used.

## Bodies

A route has the whole request body in `req.body()` before its first layer runs, up to `server.limits.maxBody`. A route added with
`app.streamed(method, path, maxBytes, handler)` reads it itself, with `req.read(&piece, 65536)` or, for uploads,
`req.multipart()`:

```xl
app.streamed("POST", "/upload", 1073741824, |req: *Request| -> Result<String, Problem> {
    local form := req.multipart()?
    local piece := String()
    while form.next()? {
        while form.read(&piece, 65536)? > 0 { piece.clear() }       // store it instead
    }
    return Result.Ok(String("done"))
})
```

A response body is streamed with `stream` or `events`.

## WebSocket

`webSocket(req, run)` answers the handshake and calls `run(ws: *WebSocketConnection)` with `receive`, `sendText`,
`sendBinary`, `ping` and `close`; it speaks through [xl-ws](https://github.com/hasirciogluhq/xl-ws).

```xl
app.get("/echo", |req: *Request| webSocket(req, |ws: *WebSocketConnection| {
    while true {
        local got := ws.receive()
        if got.isErr() { return }
        local message := got.unwrap()
        switch message {
            case Message.Text(text) { if ws.sendText(&text).isErr() { return } }
            case Message.Binary(data) { if ws.sendBinary(&data).isErr() { return } }
            case Message.Ping, Message.Pong, Message.Close { }
        }
    }
}))
```

`WebSocketOptions` sets the subprotocols, compression, message limits, the allowed `Origin` (by default that of the `Host`) and
`heartbeatMs` (30 s): a silent client is pinged and then given up. `messageTimeoutMs` (60 s) is what a client has to send one
message; over it the close is 1008. When the server stops, each client gets a close with code 1001. The connection closes when
`run` returns.

The same routes serve HTTP/1.1 and HTTP/2 (RFC 8441). An HTTP/2 client sends a `CONNECT`, which the server routes as the `GET`
it stands for, so layers and handlers see one method.

Compression is off unless `options.compression` is set. A connection that has sent a compressed message keeps about 400 KiB for
it, and one that has received one about 40 KiB; `noContextTakeover` keeps no window between messages.

## Protocol upgrades

`switchProtocols(name, run)` answers 101 and hands the connection to `run(t: *Tunnel)`, or answers 426 to a request that did not
ask for an upgrade. `t.stream` reads and writes the raw bytes.

## JSON

`@jsonable` on a class, struct or enum writes its JSON code at compile time:

```xl
@jsonable
class User {
    id: i64
    @rename("full_name") name: String
    @optional bio: String               // may be absent
    @skip secret: String                // never read or written
    tags: Vec<String>
    age: Option<i32>                    // null or absent is None
}
```

`encode(&user)` gives a `String`, `decode<User>(text)` a `Result<User, String>` whose error names the place: `items[1].x: expected a
number`. Numbers, `bool`, `String`, `Vec`, `Option`, `HashMap<String, V>` and `RawJson` work as they are; other types implement the
interface `Json`.

## Middleware

A layer gets the request and the rest of the chain. The first one added is the outermost.

```xl
app.use(|req: *Request, next: *Next| -> Response {
    if req.bearer().isNone() { return respond(problem(401, "")) }
    return next.run(req)
})
```

`app.group("/admin")` gives a `Router` for the paths below, with layers of its own. Layers hold for every route of their router,
whether it was added before or after them.

| Layer | What it does |
|---|---|
| `logger` | A line for each request: method, path, status, time |
| `recover` | A panic in a handler becomes a 500, and the server goes on |
| `requestId` | `X-Request-Id`, taken from the request or made up |
| `secureHeaders` | Headers that tell a browser to be strict |
| `Cors(origins)` | Cross-origin requests and their preflights |
| `Timeout(ms)` | 503 when the waits of a handler take too long |
| `BodyLimit(max)` | 413 for a larger body |
| `RateLimit(max, seconds)` | 429 for a client address that asks too often; at most 10000 addresses have a count of their own in a window (`clients`), the others share one |

## Compression

Nothing is compressed or decompressed unless a layer asks for it.

```xl
app.use(Compress())                              // responses, gzip or deflate by Accept-Encoding
app.group("/upload").use(Decompress())           // request bodies sent with Content-Encoding
```

`Compress` codes text-like media types (`types`, by default `COMPRESSIBLE`) of at least `smallest` bytes (1024) at `level` (6).
Buffered and streamed bodies are coded, a server-sent event is flushed at once, and `w.flush()` flushes a `stream`. `HEAD`,
ranges, upgraded connections and responses with `Cache-Control: no-transform` go out as they are. `Decompress` holds the decoded
body to the body limit of the route and answers 415 to a coding it does not read; layers added before it see the coded body.

Do not compress a response that holds a secret together with text an attacker chose: its length can give the secret away
([BREACH](https://www.breachattack.com/)). Leave such routes out of the group that compresses, or set
`Cache-Control: no-transform`.

`Files("public")` is a handler for a `*path` route: static files with their media type, `index.html`, `ETag` and `Last-Modified` from the
size and the time (not the content), `If-None-Match`, `If-Modified-Since`, `HEAD`, one `Range` with `If-Range` (206, 416) and
`Accept-Ranges`. A file is read in chunks while it is sent, so its size does not matter. A `Response` from `stream` whose `length` is
set is sent with `Content-Length` and without chunks; `Files` uses it.

## Server

```xl
local server := Server(&app)
server.host = "127.0.0.1"
server.port = 8080
return server.run()
```

It has one thread for each CPU (`threads`), with keep-alive and pipelining. A connection has a fiber while it is served. An
HTTP/1.1 one that is quiet between two requests is parked: it gives up its fiber and buffers until the client sends again. A
plain one does so after `parkAfterMs` (10 ms), so that a busy one pays nothing for it; a TLS one at once.
`server.useTls("cert.pem", "key.pem")` serves HTTPS (TLS 1.2 and 1.3). `onListen` is called when connections are
accepted.

HTTP/2 is served beside HTTP/1.1: with TLS to a client that asks for `h2` (ALPN), without TLS to one that starts with it (prior
knowledge); `server.http2 = false` turns it off. Each request of a connection runs on a fiber of its own, and a slow one holds up
no other. `maxStreams` (100) bounds the requests at once on one connection; the body limits hold for each of them.
`switchProtocols` works over HTTP/1.1 only; `webSocket` over both.

`server.limits` bounds what a client may use:

| Field | Default | Over it |
|---|---|---|
| `maxConnections` (all threads together) | 10000 | waits in the queue of the socket |
| `maxHead`, `maxHeaders` | 65536 bytes, 100 | 431 |
| `maxBody` | 1 MiB | 413 |
| `headerTimeoutMs`, for a whole head | 10 s | closed |
| `bodyTimeoutMs`, of waiting for a whole body | 60 s | 408 |
| `readTimeoutMs`, for one wait | 30 s | as above |
| `writeTimeoutMs`, for 64 KiB to be taken | 30 s | closed |
| `idleTimeoutMs`, between requests | 60 s | closed |
| `handshakeTimeoutMs`, for TLS | 10 s | closed |
| `maxStreams`, requests of one HTTP/2 connection at once | 100 | refused; too many and the connection ends |
| `maxUnread`, unread body bytes of one HTTP/2 connection | 4 MiB | the client has to wait |
| `parkAfterMs`, quiet time of a plain connection before it is parked; 0: at once | 10 ms | it gives up its fiber |

A panic in a handler is a 500, its message goes to standard error and the server goes on.

`stop()`, from any thread or handler, also before `run` listens and more than once, ends idle connections at once and gives requests
under way `graceMs`; then `run` returns. Ctrl+C and `SIGTERM` do the same, and a second one ends the program at once
([xl-signal](https://github.com/hasirciogluhq/xl-signal)). `signals = false` leaves them to the program. Windows ends a program whose
console window is closed without waiting for the requests.

Handlers run on several threads at the same time: protect what they share with a `Mutex`, as `examples/todos.xl` does. Work that
computes or blocks for long goes through `blocking(req.fiber(), f)` of xl-fiber.

## Tests without a socket

```xl
from "github.com/hasirciogluhq/xl-web/testing" import Call

local call := Call("POST", "/users")
call.json("{\"name\":\"ada\"}")
expectEq(t, call.send(&app).status, 201)
```

`overWire(&app, raw)` gives what the server would send for raw HTTP/1.1 bytes.

## Security

[docs/security.md](docs/security.md) lists the attacks xl-web defends against, each with its test.

## Limits

- Databases are packages of their own.
- A handler or layer object must not own a `String`, `Vec` or the like, because it is copied for each request. Keep a pointer to it,
  as the closures of `examples/todos.xl` do. Adding one panics at the start of the program.
- CI tests Linux and Windows; macOS is only type-checked there.

## Layout

| File | What it has |
|---|---|
| `index.xl` | All of the below except `testing` |
| `router.xl` | `Router`, `Next` |
| `request.xl` | `Request` |
| `response.xl` | `Response`, `Problem`, `Cookie`, `BodyWriter` and the functions that make them |
| `json.xl` | `Json`, `@jsonable`, `encode`, `decode` |
| `middleware.xl` | The layers above |
| `files.xl` | `Files` |
| `compression.xl` | `Compress`, `Decompress` |
| `unpack.xl` | A request body decoded as it is read |
| `multipart.xl` | `Multipart`, `Part` |
| `tunnel.xl` | `Tunnel` |
| `websocket.xl` | `webSocket`, `WebSocketOptions`, `WebSocketConnection` |
| `exchange.xl` | What a request and its response travel over |
| `target.xl` | The path and the query of a request target |
| `server.xl` | `Server`, `serve` |
| `server/limits.xl` | `ServerLimits` |
| `server/link.xl` | A socket with deadlines |
| `server/h1.xl` | One HTTP/1.1 connection |
| `server/h2.xl` | One HTTP/2 connection |
| `testing.xl` | `Call`, `get`, `overWire` |

## License

[Apache License 2.0](LICENSE). See [CONTRIBUTING.md](CONTRIBUTING.md).
