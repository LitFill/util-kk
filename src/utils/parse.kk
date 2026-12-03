// Parser helpers for std/text/parse.
//
// Lexeme combinators (lex, token), a bounded-backtracking parse handler
// (parse-bounded) with farthest-error reporting, and show/report rendering
// for parse-error values.
module parse

import std/text/parse
import util

// Returns the 1-based line and column of the position a parse result stopped
// at.
//
// The position is derived from the unconsumed input: the text before rest
// is the part of the input that was consumed.
fun parse-error/location(p: parse-error<a>) : e (int, int)
    val pre  = p.rest.before
    val text = pre.string
    val line = text.count(_ == '\n') + 1
    val col  = text.find-last("\n").maybe(pre.count + 1, _.after.count + 1)
    (line, col)

// Returns the source line that a parse result points at.
fun parse-error/line(p: parse-error<a>) : e string
    val rest = p.rest
    val pre  = rest.before.string
    val tail = pre.find-last("\n")
        .maybe(pre ++ rest.string, _.after.string ++ rest.string)
    tail.split("\n", 2).head(tail)

// Describes the input a parse result stopped at.
//
// Returns unexpected 'c' for the offending character, or
// unexpected end of input when the input is exhausted.
fun parse-error/unexpected(rest: sslice) : e string
    rest.next.maybe("unexpected end of input") fn((c, _))
        "unexpected " ++ c.show

// The message of a parse error, never empty.
//
// Leaves that fail without a message of their own pass "" (the whitespace
// and character-set combinators of std/text/parse do), and are described by
// the input they stopped at instead.
fun parse-error/message(p: parse-error<a>) : e string
    match p
        ParseError("", rest) -> rest.unexpected
        ParseError(msg, _)   -> msg
        ParseOk(_, _)        -> ""

// The message of a parse error, prefixed with what was expected.
//
// Messages that already read as a sentence (expecting end-of-input, no
// further alternatives) are left alone; only terms ("let", digit) get
// the prefix.
fun parse-error/describe(p: parse-error<a>) : e string
    match p
        ParseError("", rest) -> rest.unexpected
        ParseError(msg, _)   -> if msg.contains(" ") then msg else "expected " ++ msg
        ParseOk(_, _)        -> ""

// Renders a parse-error<a> as a human-readable string.
//
// Successful results are rendered as ParseOk(value, at line:col, rest=...)
// and failures as ParseError(message, at line:col, rest=...), where
// line:col is the 1-based position of the unconsumed input and rest is
// that input itself. The show implementation for the payload type a is
// resolved implicitly.
//
// - p: the parse result to render.
//
// Returns the string representation of p.
//
//   val result = parse(input.slice, token("let"))
//   println(result.show)  // ParseOk("let", at 1:1, rest=...)
pub fun parse-error/show(p: parse-error<a>, ?a/show: a -> e string) : e string
    val (line, col) = p.location
    match p
        ParseOk(x, rest) ->
            "ParseOk(%1, at %2:%3, rest=%4)"%^[x.show, line.show, col.show, rest.show]
        ParseError(_, rest) ->
            "ParseError(%1, at %2:%3, rest=%4)"%^[
                p.message, line.show, col.show, rest.show
            ]

// Renders a parse-error<a> as a multi-line report.
//
// The report shows the position, the source line, a caret under the offending
// character, and what was expected:
//
//   val result = "let x = 42".slice.parse-bounded {
//     token("let")
//     token("=")
//   }
//   println(result.report)
//   // at 1:5
//   //   let x = 42
//   //       ^
//   // expected "="
//
// Successful results are rendered like parse-error/show.
pub fun parse-error/report(p: parse-error<a>, ?a/show: a -> e string) : e string
    match p
        ParseOk -> p.show
        ParseError ->
            val (line, col) = p.location
            val src = p.parse-error/line
            val pad = " ".repeat(col - 1)
            "at " ++ line.show ++ ":" ++ col.show
                 ++ "\n  " ++ src
                 ++ "\n  " ++ pad ++ "^"
                 ++ "\n"   ++ p.describe

// Turns a parser into a lexeme parser by discarding trailing whitespace.
//
// The parser p is run first, and any whitespace that follows it is then
// consumed (via whitespace0) and discarded. The result of p is returned
// unchanged. Leading whitespace is not handled, so a grammar built from
// lexemes should skip any initial whitespace once, at its entry point.
//
// - p: the parser to wrap.
//
// Returns the result of p, after trailing whitespace has been consumed.
//
//   "67   \n".slice.parse {
//     with lex
//     pint()
//   } .println
//   // ^ ParseOk(67, at 1:1, rest="")
pub fun lex(p: parser<e, a>): <parse|e> a
    val x = p()
    whitespace0()
    x

// Parses an exact string and consumes any whitespace that follows it.
//
// This is the lexeme version of pstring, and is intended for keywords,
// operators and punctuation. It fails if the input does not begin with s.
//
// - s: the literal string to match.
//
// Returns the matched string.
//
//   token("let")
//   val name = p-name()
//   token("=")
//   val expr = p-expr()
//   Let(name, expr)
//   // "let    x     =    <expr>\n...rest" -> ParseOk(Let("x", <expr>), rest="...rest")
pub fun token(s: string) : parse string
    with lex
    satisfy-fail(s.show) fn(slice)
        val n = s.count
        if slice.take(n).string == s then Just((s, slice.drop(n))) else Nothing

// Runs p on input0 with bounded backtracking and farthest-error
// reporting.
//
// This is an alternative to the parse handler of std/text/parse. It
// handles the same parse effect, so every combinator of that module
// (many, sep-by, token, ...) works with it unchanged.
//
// It differs from the standard handler in the two places marked todo there:
//
// - pick is bounded by max-lookahead. When the True branch fails after
//   consuming more than max-lookahead characters, the False branch is not
//   tried and the error of the True branch is returned. Backtracking then
//   never re-scans more than max-lookahead characters per pick, at the
//   cost of rejecting inputs that need deeper lookahead. Raise the limit for
//   such grammars; 0 backtracks only when the True branch consumed
//   nothing.
// - When both branches of a pick fail, the error that consumed the most
//   input is returned instead of the first one, so the reported rest is the
//   position the parser got closest to.
//
// - input0: the input to parse.
// - p: the parser to run.
// - max-lookahead: how many characters a failing branch may consume before
//   backtracking is abandoned.
//
// Returns ParseOk with the result and the unconsumed input, or the farthest
// ParseError.
//
//   "let x".slice.parse-bounded {
//     token("let")
//     token("=")
//   }.println
//   // ^ ParseError("=", rest="x")
pub fun parse-bounded(input0 : sslice, p : () -> <parse|e> a, max-lookahead : int = 32) : e parse-error<a>
  var input := input0
  handle p
    return(x)
      ParseOk(x, input)

    fun current-input()
      input

    fun satisfy(pred)
      val inp = input
      match pred(inp)
        Just((x, cap)) -> { input := cap; Just(x) }
        Nothing        -> Nothing

    final ctl fail(msg)
      ParseError(msg, input)

    ctl pick()
      val save = input
      match resume(True)
        ParseOk(x1, rest1) -> ParseOk(x1, rest1)
        err1 ->
          input := save
          match err1
            ParseError(_, rest1) | save.count - rest1.count > max-lookahead -> err1
            _ ->
              match resume(False)
                ParseOk(x2, rest2) -> ParseOk(x2, rest2)
                err2 -> pick/farthest(err1, err2)

// Returns the error that consumed the most input, or err1 if they tie.
fun pick/farthest(err1 : parse-error<a>, err2 : parse-error<a>) : parse-error<a>
  match (err1, err2)
    (ParseError(_, rest1), ParseError(_, rest2))
        | rest2.count < rest1.count -> err2
    _ -> err1

// Run the parser on the input, converting ParseError<a> into an either<string, a>
pub fun parser/run(input: string, parser: parser<e, a>): e either<string, a>
  input.slice.parse(parser).either