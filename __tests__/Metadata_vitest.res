open Vitest

// The metadata is a plain object that Next.js reads: the tests see the names
// and the shape that reach it.
external asJson: Metadata.t => JSON.t = "%identity"

describe("Metadata.alternates", () => {
  open Expect

  test("takes the canonical address alone", () => {
    let metadata: Metadata.t = {alternates: {canonical: "/privacy"}}
    metadata
    ->asJson
    ->JSON.stringify
    ->expect
    ->toEqual(`{"alternates":{"canonical":"/privacy"}}`)
  })

  test("takes the hreflang links by language, in their order", () => {
    let metadata: Metadata.t = {
      alternates: {
        languages: Dict.fromArray([("en", "/en/x"), ("fr", "/fr/x"), ("x-default", "/en/x")]),
      },
    }
    metadata
    ->asJson
    ->JSON.stringify
    ->expect
    ->toEqual(`{"alternates":{"languages":{"en":"/en/x","fr":"/fr/x","x-default":"/en/x"}}}`)
  })

  test("takes both", () => {
    let metadata: Metadata.t = {
      alternates: {canonical: "/en/x", languages: Dict.fromArray([("fr", "/fr/x")])},
    }
    metadata
    ->asJson
    ->JSON.stringify
    ->expect
    ->toEqual(`{"alternates":{"canonical":"/en/x","languages":{"fr":"/fr/x"}}}`)
  })
})
