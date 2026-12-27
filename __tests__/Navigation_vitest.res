open Vitest

// The context `useParams` of Next.js reads, which the App Router fills. The
// path is internal to Next.js: an upgrade may move it, and then this test
// fails to load.
@module("next/dist/shared/lib/hooks-client-context.shared-runtime")
external pathParamsContext: React.Context.t<Nullable.t<dict<string>>> = "PathParamsContext"

// What a component reads of the parameters, rendered with the real hook.
module Lang = {
  @react.component
  let make = () =>
    switch Navigation.useParamsOption() {
    | Some(params) => params->Dict.get("lang")->Option.getOr("no lang")
    | None => "no parameters"
    }->React.string
}

let render = params =>
  React.createElement(
    React.Context.provider(pathParamsContext),
    {value: params, children: <Lang />},
  )->ReactDOMServer.renderToStaticMarkup

describe("Navigation.useParamsOption", () => {
  open Expect

  test("gives the parameters of the address inside the App Router", () => {
    Nullable.make(dict{"lang": "hu"})->render->expect->toEqual("hu")
  })

  test("gives the parameters when the address has none", () => {
    Nullable.make(Dict.make())->render->expect->toEqual("no lang")
  })

  test("gives None for the null of the Pages Router", () => {
    Nullable.null->render->expect->toEqual("no parameters")
  })

  test("gives None in a component rendered on its own", () => {
    <Lang />->ReactDOMServer.renderToStaticMarkup->expect->toEqual("no parameters")
  })
})
