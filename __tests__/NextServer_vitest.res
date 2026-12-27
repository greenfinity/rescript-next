open Vitest
open NextServer

// The real next/server: the tests see what Next.js does with each call.

// What `make` was given, read back from the request it made.
@get external method: NextRequest.t => string = "method"

let request = (~cookie=?, url) => {
  let headers = Fetch.Headers.make()
  cookie->Option.forEach(value => headers->Fetch.Headers.set("cookie", value))
  NextRequest.make(url, ~init={headers: headers})
}

describe("NextServer.NextRequest", () => {
  open Expect

  test("make takes an absolute URL alone", () => {
    let {nextUrl} = NextRequest.make("http://localhost/docs/intro?page=2")
    (nextUrl.pathname, nextUrl.search, nextUrl.href)
    ->expect
    ->toEqual(("/docs/intro", "?page=2", "http://localhost/docs/intro?page=2"))
  })

  test("make takes the method and the headers", () => {
    let headers = Fetch.Headers.make()
    headers->Fetch.Headers.set("rsc", "1")
    let request = NextRequest.make("http://localhost/", ~init={method: "POST", headers})
    (request->method, request.headers->Fetch.Headers.get("rsc"))
    ->expect
    ->toEqual(("POST", Some("1")))
  })

  test("make gives a GET without a method", () => {
    NextRequest.make("http://localhost/")->method->expect->toEqual("GET")
  })

  test("reads the cookies of the request", () => {
    let {cookies} = request("http://localhost/", ~cookie="theme=dark; other=1")
    (
      cookies->Cookies.get("theme")->Option.map(cookie => cookie.value),
      cookies->Cookies.get("missing"),
      cookies->Cookies.has("other"),
    )
    ->expect
    ->toEqual((Some("dark"), None, true))
  })

  test("URL.clone gives a copy, and setPathname changes the copy alone", () => {
    let {nextUrl} = request("http://localhost/?page=2")
    let url = nextUrl->NextRequest.URL.clone
    url->NextRequest.URL.setPathname("/login")
    (url.pathname, url.href, nextUrl.pathname, nextUrl.href)
    ->expect
    ->toEqual(("/login", "http://localhost/login?page=2", "/", "http://localhost/?page=2"))
  })
})

describe("NextServer.NextResponse", () => {
  open Expect

  let header = (response, name) => response->NextResponse.headers->Fetch.Headers.get(name)

  test("rewrite names the address the answer is taken from", () => {
    let response = NextResponse.rewrite("http://localhost/not-found")
    (response->NextResponse.status, response->header("x-middleware-rewrite"))
    ->expect
    ->toEqual((200, Some("http://localhost/not-found")))
  })

  test("rewrite takes a status", () => {
    let response = NextResponse.rewrite("http://localhost/not-found", ~options={status: 404})
    (response->NextResponse.status, response->header("x-middleware-rewrite"))
    ->expect
    ->toEqual((404, Some("http://localhost/not-found")))
  })

  test("rewrite takes headers of the response", () => {
    let headers = Fetch.Headers.make()
    headers->Fetch.Headers.set("Cache-Control", "no-store")
    let response = NextResponse.rewrite("http://localhost/home", ~options={headers: headers})
    (response->header("cache-control"), response->header("x-middleware-rewrite"))
    ->expect
    ->toEqual((Some("no-store"), Some("http://localhost/home")))
  })

  test("rewrite takes headers of the request", () => {
    let headers = Fetch.Headers.make()
    headers->Fetch.Headers.set("x-user", "anna")
    let response = NextResponse.rewrite(
      "http://localhost/home",
      ~options={request: {headers: headers}},
    )
    (
      response->header("x-middleware-request-x-user"),
      response->header("x-middleware-override-headers"),
    )
    ->expect
    ->toEqual((Some("anna"), Some("x-user")))
  })

  test("a rewrite to the changed clone of the request's address keeps the query", () => {
    let {nextUrl} = request("http://localhost/docs/missing?page=2")
    let url = nextUrl->NextRequest.URL.clone
    url->NextRequest.URL.setPathname("/not-found")
    NextResponse.rewrite(url.href, ~options={status: 404})
    ->header("x-middleware-rewrite")
    ->expect
    ->toEqual(Some("http://localhost/not-found?page=2"))
  })

  test("status and headers read a redirect", () => {
    let response = NextResponse.redirect("http://localhost/login")
    (response->NextResponse.status, response->header("location"))
    ->expect
    ->toEqual((307, Some("http://localhost/login")))
  })

  test("headers sets a header of the response", () => {
    let response = NextResponse.redirect("http://localhost/login", ~status=308)
    response->NextResponse.headers->Fetch.Headers.set("Cache-Control", "private, no-store")
    (response->NextResponse.status, response->header("cache-control"))
    ->expect
    ->toEqual((308, Some("private, no-store")))
  })

  test("status reads the 200 of next", () => {
    let response = NextResponse.next({})
    (response->NextResponse.status, response->header("x-middleware-next"))
    ->expect
    ->toEqual((200, Some("1")))
  })

  test("the cookies of the response set a cookie with its options", () => {
    let response = NextResponse.next({})
    response
    ->NextResponse.cookies
    ->Cookies.set("theme", "dark", ~options={path: "/", maxAge: 60, sameSite: #lax})
    response
    ->header("set-cookie")
    ->Option.map(value => value->String.replaceRegExp(/ Expires=[^;]*;/, ""))
    ->expect
    ->toEqual(Some("theme=dark; Path=/; Max-Age=60; SameSite=lax"))
  })

  // The records that existed before `RewriteOptions` keep their fields:
  // `status` without a type is the status of `options`, `request` and
  // `headers` are the fields of `nextOptions`.
  test("options and nextOptions are still what their fields mean", () => {
    let options = {NextResponse.status: NotFound}
    let headers = Fetch.Headers.make()
    let nextOptions = {NextResponse.request: {headers: headers}}
    let request = NextRequest.make("http://localhost/")
    let ofRequest = request => request.NextRequest.headers
    (
      options.status,
      nextOptions.request->Option.isSome,
      request->ofRequest->Fetch.Headers.has("cookie"),
    )
    ->expect
    ->toEqual((Some(NotFound), true, false))
  })
})
