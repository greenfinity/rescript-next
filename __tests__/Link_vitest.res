open Vitest

// Renders the real next/link (outside a Next.js app it renders its <a>
// without a router), so the tests see the attribute names that reach the DOM.
let render = element => element->ReactDOMServer.renderToStaticMarkup

describe("Next.Link", () => {
  open Expect

  test("renders its href, className and children", () => {
    <Next.Link href="/about" className="menu"> {"About"->React.string} </Next.Link>
    ->render
    ->expect
    ->toEqual(`<a class="menu" href="/about">About</a>`)
  })

  test("passes ariaLabel as aria-label", () => {
    <Next.Link href="/" ariaLabel="Front page"> {"Home"->React.string} </Next.Link>
    ->render
    ->expect
    ->toEqual(`<a aria-label="Front page" href="/">Home</a>`)
  })

  test("passes ariaCurrent as aria-current", () => {
    <Next.Link href="/about" ariaCurrent=#page> {"About"->React.string} </Next.Link>
    ->render
    ->expect
    ->toEqual(`<a aria-current="page" href="/about">About</a>`)
  })

  test("passes title, id, target and rel", () => {
    <Next.Link href="/about" title="About us" id="about" target="_blank" rel="noopener">
      {"About"->React.string}
    </Next.Link>
    ->render
    ->expect
    ->toEqual(`<a title="About us" id="about" target="_blank" rel="noopener" href="/about">About</a>`)
  })
})
