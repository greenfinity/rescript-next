open Vitest

// The context `useParams` of Next.js reads. The App Router fills it with the
// parameters of the address; the Pages Router fills it with `null` while its
// router is not ready, and with the parameters once it is. The path is
// internal to Next.js: an upgrade may move it, and then this test fails to
// load.
@module("next/dist/shared/lib/hooks-client-context.shared-runtime")
external pathParamsContext: React.Context.t<Nullable.t<dict<string>>> = "PathParamsContext"

// What a component reads of the parameters, rendered with the real hook.
module Team = {
  @react.component
  let make = () =>
    switch Navigation.useParamsOption() {
    | Some(params) => params->Dict.get("team")->Option.getOr("no team")
    | None => "no parameters"
    }->React.string
}

let render = params =>
  React.createElement(
    React.Context.provider(pathParamsContext),
    {value: params, children: <Team />},
  )->ReactDOMServer.renderToStaticMarkup

describe("Navigation.useParamsOption", () => {
  open Expect

  test("gives the parameters of the address when the context has them", () => {
    Nullable.make(dict{"team": "docs"})->render->expect->toEqual("docs")
  })

  test("gives the parameters when the address has none", () => {
    Nullable.make(Dict.make())->render->expect->toEqual("no team")
  })

  test("gives None while the context holds null (a router that is not ready)", () => {
    Nullable.null->render->expect->toEqual("no parameters")
  })

  test("gives None in a component rendered on its own", () => {
    <Team />->ReactDOMServer.renderToStaticMarkup->expect->toEqual("no parameters")
  })
})
