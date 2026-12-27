// --
// app routes support
// --

module NextRequest = {
  @deprecated("Use Cookies instead")
  module Cookies = Cookies

  module URL = {
    type t = {
      ...Url.URL.t,
      // According to the docs, these should exist:
      // basePath: string,
      // buildId?: string,
    }

    /* A copy of the address, to change and hand on: the request's own
     * `nextUrl` is not to be changed. For the redirect or the rewrite of a
     * proxy to another path of the same site, with the query kept:
     *
     *   let url = request.nextUrl->NextRequest.URL.clone
     *   url->NextRequest.URL.setPathname("/login")
     *   NextResponse.redirect(url.href)
     */
    @send external clone: t => t = "clone"

    /* Sets the path of the address; `href` follows it. A setter, because the
     * fields of `t` are read-only. */
    @set external setPathname: (t, string) => unit = "pathname"
  }

  type geo = {
    city: option<string>,
    country: option<string>,
    flag: option<string>,
    countryRegion: option<string>,
    region: option<string>,
    latitude: option<string>,
    longitude: option<string>,
    postalCode: option<string>,
  }

  type t = {
    headers: Fetch.Headers.t,
    nextUrl: URL.t,
    cookies: GreenfinityNext.Cookies.t,
  }

  /* The init of `make`. In a module of its own, so that `headers` without a
   * type still means the field of `t` in this one. */
  module Init = {
    type t = {method?: string, headers?: Fetch.Headers.t}
  }

  /* `new NextRequest(url, init)`, with an absolute URL: the request a test
   * hands to a proxy or to a route handler. Next.js makes the real ones. */
  @module("next/server") @new
  external make: (string, ~init: Init.t=?) => t = "NextRequest"

  @send external json: t => promise<JSON.t> = "json"

  @module("@vercel/functions") external geolocation: t => geo = "geolocation"
  @module("@vercel/functions") external ipAddress: t => option<string> = "ipAddress"
}

module NextResponse = {
  type t

  type status =
    | @as(200) Success
    | @as(400) BadRequest
    | @as(403) Forbidden
    | @as(404) NotFound
    | @as(500) ServerError

  exception ApiError(status)

  type options = {status?: status, statusText?: string, headers?: Fetch.Headers.t}

  @module("next/server") @new
  external make: ('a, ~options: options=?) => promise<t> = "NextResponse"
  @module("next/server") @scope("NextResponse")
  external json: (JSON.t, ~options: options=?) => promise<t> = "json"

  /* `next` can be called either with
   * `{request: {headers}}` or with `{headers}`.
   */
  type nextOptionsHeaders = {headers: Fetch.Headers.t}
  type nextOptions = {
    request?: nextOptionsHeaders,
    headers?: Fetch.Headers.t,
  }
  @module("next/server") @scope("NextResponse")
  external next: nextOptions => t = "next"

  /* Redirect to an absolute URL (build it from the request's nextUrl.origin).
   * Defaults to 307; pass ~status for 301/302/308. */
  @module("next/server") @scope("NextResponse")
  external redirect: (string, ~status: int=?) => t = "redirect"

  /* The init of `rewrite`. In a module of its own, so that `status` and
   * `headers` without a type still mean the fields of `options` and
   * `nextOptions` in this one. The status is a plain int, as in `redirect`. */
  module RewriteOptions = {
    type t = {
      status?: int,
      headers?: Fetch.Headers.t,
      request?: nextOptionsHeaders,
    }
  }

  /* Answer the request with another address of the site, given as an absolute
   * URL (`nextUrl.href`, or a clone of `nextUrl` with another path: see
   * `NextRequest.URL.clone`); the address in the browser stays. For a proxy
   * (middleware). With `~options={status: 404}` the answer carries that
   * status: a "not found" page that is an ordinary page of the site. Next.js
   * does not document that the status is kept (its router copies it): check
   * it after an upgrade. */
  @module("next/server") @scope("NextResponse")
  external rewrite: (string, ~options: RewriteOptions.t=?) => t = "rewrite"

  /* The RESPONSE cookie store (Set-Cookie): what a middleware/route handler
   * sets on the way out — distinct from the request store on NextRequest.t.
   * The shared Cookies surface (get/set/delete/…) fits both. */
  @get
  external cookies: t => GreenfinityNext.Cookies.t = "cookies"

  /* The headers of the response, to read or to set (`Cache-Control` on a
   * redirect), and its status: a NextResponse is a web Response. */
  @get external headers: t => Fetch.Headers.t = "headers"
  @get external status: t => int = "status"
}

module Middleware = {
  type config = {matcher: array<string>}
}
