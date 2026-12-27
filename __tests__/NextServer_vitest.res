open Vitest
open NextServer

// The real next/server: the tests see what Next.js does with each call.
let request = (~cookie=?, url) => {
  let headers = Fetch.Headers.make()
  cookie->Option.forEach(value => headers->Fetch.Headers.set("cookie", value))
  NextRequest.make(url, ~init={headers: headers})
}

describe("NextServer.NextRequest", () => {
  open Expect

  test("make takes an absolute URL alone", () => {
    let {nextUrl} = NextRequest.make("http://localhost/hu/privacy?utm=1")
    (nextUrl.pathname, nextUrl.search, nextUrl.href)
    ->expect
    ->toEqual(("/hu/privacy", "?utm=1", "http://localhost/hu/privacy?utm=1"))
  })

  test("make takes the method and the headers", () => {
    let headers = Fetch.Headers.make()
    headers->Fetch.Headers.set("rsc", "1")
    let request = NextRequest.make("http://localhost/", ~init={method: "POST", headers})
    request.headers->Fetch.Headers.get("rsc")->expect->toEqual(Some("1"))
  })

  test("reads the cookies of the request", () => {
    let {cookies} = request("http://localhost/", ~cookie="lang=hu; other=1")
    (
      cookies->Cookies.get("lang")->Option.map(cookie => cookie.value),
      cookies->Cookies.get("missing"),
      cookies->Cookies.has("other"),
    )
    ->expect
    ->toEqual((Some("hu"), None, true))
  })

  test("URL.clone gives a copy, and setPathname changes the copy alone", () => {
    let {nextUrl} = request("http://localhost/?utm=1")
    let url = nextUrl->NextRequest.URL.clone
    url->NextRequest.URL.setPathname("/hu")
    (url.pathname, url.href, nextUrl.pathname, nextUrl.href)
    ->expect
    ->toEqual(("/hu", "http://localhost/hu?utm=1", "/", "http://localhost/?utm=1"))
  })
})

describe("NextServer.NextResponse", () => {
  open Expect

  let header = (response, name) => response->NextResponse.headers->Fetch.Headers.get(name)

  test("rewrite names the address the answer is taken from", () => {
    let response = NextResponse.rewrite("http://localhost/hu/not-found")
    (response->NextResponse.status, response->header("x-middleware-rewrite"))
    ->expect
    ->toEqual((200, Some("http://localhost/hu/not-found")))
  })

  test("rewrite takes a status", () => {
    let response = NextResponse.rewrite("http://localhost/hu/not-found", ~options={status: 404})
    (response->NextResponse.status, response->header("x-middleware-rewrite"))
    ->expect
    ->toEqual((404, Some("http://localhost/hu/not-found")))
  })

  test("rewrite takes headers of the response", () => {
    let headers = Fetch.Headers.make()
    headers->Fetch.Headers.set("Cache-Control", "no-store")
    let response = NextResponse.rewrite("http://localhost/en", ~options={headers: headers})
    (response->header("cache-control"), response->header("x-middleware-rewrite"))
    ->expect
    ->toEqual((Some("no-store"), Some("http://localhost/en")))
  })

  test("rewrite takes headers of the request", () => {
    let headers = Fetch.Headers.make()
    headers->Fetch.Headers.set("x-language", "hu")
    let response = NextResponse.rewrite(
      "http://localhost/en",
      ~options={request: {headers: headers}},
    )
    (
      response->header("x-middleware-request-x-language"),
      response->header("x-middleware-override-headers"),
    )
    ->expect
    ->toEqual((Some("hu"), Some("x-language")))
  })

  test("a rewrite to the changed clone of the request's address keeps the query", () => {
    let {nextUrl} = request("http://localhost/en/unknown?utm=1")
    let url = nextUrl->NextRequest.URL.clone
    url->NextRequest.URL.setPathname("/en/not-found")
    NextResponse.rewrite(url.href, ~options={status: 404})
    ->header("x-middleware-rewrite")
    ->expect
    ->toEqual(Some("http://localhost/en/not-found?utm=1"))
  })

  test("status and headers read a redirect", () => {
    let response = NextResponse.redirect("http://localhost/en")
    (response->NextResponse.status, response->header("location"))
    ->expect
    ->toEqual((307, Some("http://localhost/en")))
  })

  test("headers sets a header of the response", () => {
    let response = NextResponse.redirect("http://localhost/en", ~status=308)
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
    ->Cookies.set("lang", "hu", ~options={path: "/", maxAge: 60, sameSite: #lax})
    response
    ->header("set-cookie")
    ->Option.map(value => value->String.replaceRegExp(/ Expires=[^;]*;/, ""))
    ->expect
    ->toEqual(Some("lang=hu; Path=/; Max-Age=60; SameSite=lax"))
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
