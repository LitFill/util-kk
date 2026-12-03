// # Example: using `util`
//
// Demonstrates the string-templating operators and the parser helpers
// from `util`, by parsing a minimal `let <name> = <integer>` binding.
//
// Run with:
//   nix develop
//   koka -e example.kk
module example

import std/text/parse
import std/time/timer

import src/util
import src/utils/parse

// Parses a binding such as `let answer = 42`.
//
// `token` and `lex` consume trailing whitespace, so the grammar never needs to
// mention whitespace explicitly.
fun binding() : parse (string, int)
  token("let")
  val name = lex({ many1(alpha).string })
  token("=")
  val value = lex(pint)
  (name, value)

// Parses `input` and prints the outcome using the `show` function from `util`.
fun report(input: string) : console ()
  val result = parse(input.slice, binding)
  println("%1 => %2"%^[input.show, result.show])

fun main()
  // Single placeholder: the leading `%` is optional and added automatically.
  val greeting = "%greeting, %name!"!^("greeting", "Hello")!^("name", "World")
  println(greeting)  // Hello, World!

  // Multiple named placeholders in one call.
  val summary = "%user logged in from %host"!^^[("user", "LitFill"), ("host", "localhost")]
  println(summary)  // LitFill logged in from localhost

  // Positional placeholders.
  println("%1 + %2 = %3"%^[1, 2, 3])  // 1 + 2 = 3

  // Parsing: one valid input and one invalid input.
  report("let answer = 42")  // ParseOk((answer, 42), rest=...)
  report("val answer = 42")  // ParseError(..., rest=...)

effect amb
  ctl amb(xs : list<a>) : a
  ctl fail() : b

fun solutions(action : () -> <amb|e> a) : e list<a>
  with handler
    return(x) [x]
    ctl fail() []
    ctl amb(xs) xs.flatmap(fn(x) resume(x))
  action()

fun pythag(n : int) : amb (int, int, int)
  val a = amb(list(1, n))
  val b = amb(list(a, n))
  val c = amb(list(b, n))
  if a*a + b*b != c*c then fail()
  (a, b, c)

fun grid(n : int)
  val r = amb(list(1, n))
  val c = amb(list(1, n))
  print(r*100+c); print(" ")
  (r, c)

type void

alias not<a> = a -> void

fun puzzle1(x : a): not<not<a>>
  fn(na) na(x)

fun puzzle2(nna: not<not<a>>): exn a
  throw("unimplemenable")

fun puzzle3(nnna: not<not<not<a>>>): not<a>
  fn(x) nnna fn(na) na(x)

fun puzzle(f: either<a, b> -> e c): (a -> e c, b -> e c)
  fun left(l)  l.Left.f
  fun right(r) r.Right.f
  (left, right)
