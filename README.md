# xl-web

A web framework for [xlang](https://github.com/hasirciogluhq/xlang): router, middleware, typed JSON and a server that uses every
CPU. It runs on the fibers of [xl-fiber](https://github.com/hasirciogluhq/xl-fiber), so a handler that waits is written like one
that blocks.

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

It needs xlc v1.0.0-rc.19 and xl-std v1.13.0, or newer.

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

`Request` has `method`, `path`, `param`, `int`, `query`, `queryInt`, `header`, `cookie`, `form`, `bearer`, `basic`, `body`, `json<T>`,
`remote`, `fiber`, and `set` / `get<T>` for what middleware leaves for the handler.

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
| `compress` | gzip for text of 1 KiB and more |
| `Decompress(max)` | Unpacks a gzip request body: 413 over `max` bytes, 400 when damaged, 415 for another coding |
| `Cors(origins)` | Cross-origin requests and their preflights |
| `Timeout(ms)` | 503 when the waits of a handler take too long |
| `BodyLimit(max)` | 413 for a larger body |
| `RateLimit(max, seconds)` | 429 for a client address that asks too often; at most 10000 addresses have a count of their own in a window (`clients`), the others share one |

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

It has one thread for each CPU (`threads`) and one fiber for each connection. `timeoutMs` bounds each wait on a client,
`maxConnections` the connections of a thread, `maxBody` the bytes of a request body as it is sent (1 MiB at first). `onListen` is called when connections are accepted.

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

## Limits

- A request body is held in memory as a whole.
- There is no HTTPS yet: put a proxy in front.
- WebSocket and databases are packages of their own.
- `%2F` in a path is a `/` before routes are matched.
- Without `recover` a panic in a handler ends the program.
- A handler or layer object must not own a `String`, `Vec` or the like, because it is copied for each request. Keep a pointer to it,
  as the closures of `examples/todos.xl` do. Adding one panics at the start of the program.
- macOS is type-checked, not yet tested.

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
| `server.xl` | `Server`, `serve` |
| `testing.xl` | `Call`, `get` |

## License

[Apache License 2.0](LICENSE). See [CONTRIBUTING.md](CONTRIBUTING.md).
