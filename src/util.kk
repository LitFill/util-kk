// # Utilities
//
// A small collection of general-purpose helpers used across personal projects.
// The contents fall into four groups:
//
// - Infix operators for string templating, which substitute `%`-prefixed
//   placeholders with replacement values.
// - Helpers for working with `std/text/parse`, including a `show`
//   implementation for parse results, lexeme-style combinators, and
//   `parse-bounded`, an alternative to the standard `parse` handler with
//   bounded backtracking and farthest-error reporting.
// - Helpers for `maybe` and `list` values, such as `maybe/flatmap`,
//   `maybe/zipwith`, and `list/map-maybe`.
// - Control-flow helpers, such as `and-then` and `forever`.
module util

import std/text/parse

pub infixl 65 (!^), (!^^), (%^)

// Replaces every occurrence of a single placeholder in a string.
//
// The placeholder is given as the first element of `conversion`, and its
// replacement as the second. If the placeholder does not begin with `%`, the
// prefix is added automatically, so `"name"` and `"%name"` are equivalent.
//
// - `str`: the template string to operate on.
// - `conversion`: a `(placeholder, replacement)` pair.
//
// Returns a new string with all occurrences of the placeholder replaced.
//
// ```koka
// fun example()
//   val msg = replace-placeholder("Hello, %name!", ("%name", "World"))
//   println(msg)  // Hello, World!
// ```
pub fun replace-placeholder(str: string, conversion: (string, string)): string
    val (ptrn, repl)  = conversion
    val ptrn' = if ptrn.starts-with("%").is-just then ptrn else "%" ++ ptrn
    str.replace-all(ptrn', repl)

// Replaces every occurrence of a single placeholder in a string.
//
// The placeholder is given as the first element of `conversion`, and its
// replacement as the second. If the placeholder does not begin with `%`, the
// prefix is added automatically, so `"name"` and `"%name"` are equivalent.
//
// - `str`: the template string to operate on.
// - `conversion`: a `(placeholder, replacement)` pair.
//
// Returns a new string with all occurrences of the placeholder replaced.
//
// ```koka
// fun example()
//   val msg = "%greeting, %name!"!^("%greeting", "Hello")!^("%name", "World")
//   println(msg)  // Hello, World!
// ```
pub fun (!^)(str: string, conversion: (string, string)): string
    replace-placeholder(str, conversion)

// Replaces every occurrence of a single placeholder in a string.
//
// The placeholder is given as the first element of `conversion`, and its
// replacement as the second. The replacement is a showable type (has a show
// function). If the placeholder does not begin with `%`, the prefix is added
// automatically, so `"name"` and `"%name"` are equivalent.
//
// - `str`: the template string to operate on.
// - `conversion`: a `(placeholder, replacement)` pair.
//
// Returns a new string with all occurrences of the placeholder replaced.
//
// ```koka
// fun example()
//   val msg = "Showing list: %list."!^("%list", [1, 2, 3, 4])
//   println(msg)  // "Showing list: [1, 2, 3, 4]."
// ```
pub fun default/(!^)(str: string, conversion: (string, a), ?show: a -> e string) : e string
    val (ptrn, repl)  = conversion
    val ptrn' = if ptrn.starts-with("%").is-just then ptrn else "%" ++ ptrn
    str.replace-all(ptrn', repl.show)

// Replaces multiple named placeholders in a string.
//
// This is the list-based counterpart of `(!^)`. Each `(placeholder,
// replacement)` pair is applied in list order via a left fold, so later
// conversions operate on the output of earlier ones.
//
// - `str`: the template string to operate on.
// - `conversions`: a list of `(placeholder, replacement)` pairs.
//
// Returns a new string with all placeholders replaced.
//
// ```koka
// fun example()
//   val msg = replace-placeholders(
//       "%greeting, %name!",
//       [("%greeting", "Hello"), ("%name", "World")])
//   println(msg)  // Hello, World!
// ```
pub fun replace-placeholders(str: string, conversions: list<(string, string)>): string
    conversions.foldl(str, _!^_)

// Replaces multiple named placeholders in a string.
//
// This is the list-based counterpart of `(!^)`. Each `(placeholder,
// replacement)` pair is applied in list order via a left fold, so later
// conversions operate on the output of earlier ones.
//
// - `str`: the template string to operate on.
// - `conversions`: a list of `(placeholder, replacement)` pairs.
//
// Returns a new string with all placeholders replaced.
//
// ```koka
// fun example()
//   val msg = "%greeting, %name!"!^^[
//         ("%greeting", "Hello")
//       , ("%name", "World")
//       ]
//   println(msg)  // Hello, World!
// ```
pub fun (!^^)(str: string, conversions: list<(string, string)>): string
    conversions.foldl(str, _!^_)

// Replaces multiple named placeholders in a string.
//
// This is the list-based counterpart of `default/(!^)`. Each `(placeholder,
// replacement)` pair is applied in list order via a left fold, so later
// conversions operate on the output of earlier ones.
//
// - `str`: the template string to operate on.
// - `conversions`: a list of `(placeholder, replacement)` pairs.
//
// Returns a new string with all placeholders replaced.
//
// ```koka
// fun example()
//   val msg = "%greeting, %name!"!^^[("%greeting", "Hello"), ("%name", "World")]
//   println(msg)  // Hello, World!
// ```
pub fun default/(!^^)(str: string, conversions: list<(string, a)>, ?a/show: a -> e string): e string
    conversions.foldl(str, _!^_)

// Replaces positional placeholders (`%1`, `%2`, ...) with values from a list.
//
// Placeholders are numbered starting at 1, and the n-th element of `repls`
// replaces every occurrence of `%n`. Replacements are applied sequentially,
// from `%1` upward.
//
// - `str`: the template string to operate on.
// - `repls`: the replacement values, in positional order.
//
// Returns a new string with all positional placeholders replaced.
//
// Note: because replacement is textual and sequential, `%1` is a prefix of
// `%10`. Lists with ten or more elements may therefore produce incorrect
// output. Likewise, if a replacement value itself contains a placeholder
// (e.g. `"%2"`), it may be substituted by a later pass.
//
// ```koka
// fun example()
//   val msg = replreplace-positional("%1, %2!", ["Hello", "World"])
//   println(msg)  // Hello, World!
// ```
pub fun replace-positional(str: string, repls: list<string>): string
    list(1, repls.length)
    .map("%" ++ _.show)
    .zip(repls)
    .foldl(str) fn(z, (ix, x))
        z.replace-all(ix, x)

// Replaces positional placeholders (`%1`, `%2`, ...) with values from a list.
//
// Placeholders are numbered starting at 1, and the n-th element of `repls`
// replaces every occurrence of `%n`. Replacements are applied sequentially,
// from `%1` upward.
//
// - `str`: the template string to operate on.
// - `repls`: the replacement values, in positional order.
//
// Returns a new string with all positional placeholders replaced.
//
// Note: because replacement is textual and sequential, `%1` is a prefix of
// `%10`. Lists with ten or more elements may therefore produce incorrect
// output. Likewise, if a replacement value itself contains a placeholder
// (e.g. `"%2"`), it may be substituted by a later pass.
//
// ```koka
// fun example()
//   val msg = "%1, %2!"%^["Hello", "World"]
//   println(msg)  // Hello, World!
// ```
pub fun (%^)(str: string, repls: list<string>): string
    replace-positional(str, repls)

// Replaces positional placeholders (`%1`, `%2`, ...) with values from a list.
//
// Placeholders are numbered starting at 1, and the n-th element of `repls`
// replaces every occurrence of `%n`. Replacements are applied sequentially,
// from `%1` upward. The `repls` should have a show function.
//
// - `str`: the template string to operate on.
// - `repls`: the replacement values, in positional order.
//
// Returns a new string with all positional placeholders replaced.
//
// Note: because replacement is textual and sequential, `%1` is a prefix of
// `%10`. Lists with ten or more elements may therefore produce incorrect
// output. Likewise, if a replacement value itself contains a placeholder
// (e.g. `"%2"`), it may be substituted by a later pass.
//
// ```koka
// fun example()
//   val msg = "%1, %2!"%^["Hello", "World"]
//   println(msg)  // Hello, World!
// ```
pub fun default/(%^)(str: string, repls: list<a>, ?a/show: a -> e string): e string
    list(1, repls.length)
    .map("%" ++ _.show)
    .zip(repls)
    .foldl(str) fn(z, (ix, x))
        z.replace-all(ix, x.show)

// Returns the 1-based line and column of the position a parse result stopped
// at.
//
// The position is derived from the unconsumed input: the text before `rest`
// is the part of the input that was consumed.
fun parse-error/at(p: parse-error<a>) : e (int, int)
    val rest = match p
        ParseOk(_, r)    -> r
        ParseError(_, r) -> r
    val pre  = rest.before
    val text = pre.string
    val line = pred/count(text, fn(c) c == '\n') + 1
    val col  = match text.find-last("\n")
        Just(nl) -> nl.after.count + 1
        Nothing  -> pre.count + 1
    (line, col)

// Returns the source line that a parse result points at.
fun parse-error/line(p: parse-error<a>) : e string
    val rest = match p
        ParseOk(_, r)    -> r
        ParseError(_, r) -> r
    val pre  = rest.before.string
    val tail = match pre.find-last("\n")
        Just(nl) -> nl.after.string ++ rest.string
        Nothing  -> pre ++ rest.string
    splitn/split(tail, "\n", 2).head.default(tail)

// Describes the input a parse result stopped at.
//
// Returns `unexpected 'c'` for the offending character, or
// `unexpected end of input` when the input is exhausted.
fun parse-error/unexpected(rest: sslice) : e string
    match rest.next
        Just((c, _)) -> "unexpected " ++ c.show
        Nothing      -> "unexpected end of input"

// The message of a parse error, never empty.
//
// Leaves that fail without a message of their own pass `""` (the whitespace
// and character-set combinators of `std/text/parse` do), and are described by
// the input they stopped at instead.
fun parse-error/message(p: parse-error<a>) : e string
    match p
        ParseError("", rest) -> parse-error/unexpected(rest)
        ParseError(msg, _)   -> msg
        ParseOk(_, _)        -> ""

// The message of a parse error, prefixed with what was expected.
//
// Messages that already read as a sentence (`expecting end-of-input`, `no
// further alternatives`) are left alone; only terms (`"let"`, `digit`) get
// the prefix.
fun parse-error/describe(p: parse-error<a>) : e string
    match p
        ParseError("", rest) -> parse-error/unexpected(rest)
        ParseError(msg, _)   -> if msg.contains(" ") then msg else "expected " ++ msg
        ParseOk(_, _)        -> ""

// Renders a `parse-error<a>` as a human-readable string.
//
// Successful results are rendered as `ParseOk(value, at line:col, rest=...)`
// and failures as `ParseError(message, at line:col, rest=...)`, where
// `line:col` is the 1-based position of the unconsumed input and `rest` is
// that input itself. The `show` implementation for the payload type `a` is
// resolved implicitly.
//
// - `p`: the parse result to render.
//
// Returns the string representation of `p`.
//
// ```koka
// fun example()
//   val result = parse(input.slice, token("let"))
//   println(result.show)  // ParseOk("let", at 1:1, rest=...)
// ```
pub fun parse-error/show(p: parse-error<a>, ?a/show: a -> e string) : e string
    val (line, col) = parse-error/at(p)
    match p
        ParseOk(x, rest) ->
            "ParseOk(%1, at %2:%3, rest=%4)"%^[x.show, line.show, col.show, rest.show]
        ParseError(_, rest) ->
            "ParseError(%1, at %2:%3, rest=%4)"%^[
                parse-error/message(p), line.show, col.show, rest.show]

// Renders a `parse-error<a>` as a multi-line report.
//
// The report shows the position, the source line, a caret under the offending
// character, and what was expected:
//
// ```koka
// fun example()
//   val result = "let x = 42".slice.parse-bounded {
//     token("let")
//     token("=")
//   }
//   println(result.report)
//   // 1:5
//   //   let x = 42
//   //       ^
//   // expected "="
// ```
//
// Successful results are rendered like `parse-error/show`.
pub fun parse-error/report(p: parse-error<a>, ?a/show: a -> e string) : e string
    val (line, col) = parse-error/at(p)
    match p
        ParseOk(_, _) -> parse-error/show(p)
        ParseError(_, _) ->
            val src = parse-error/line(p)
            val pad = " ".repeat(col - 1)
            line.show ++ ":" ++ col.show
                ++ "\n  " ++ src
                ++ "\n  " ++ pad ++ "^"
                ++ "\n" ++ parse-error/describe(p)

// Turns a parser into a lexeme parser by discarding trailing whitespace.
//
// The parser `p` is run first, and any whitespace that follows it is then
// consumed (via `whitespace0`) and discarded. The result of `p` is returned
// unchanged. Leading whitespace is not handled, so a grammar built from
// lexemes should skip any initial whitespace once, at its entry point.
//
// - `p`: the parser to wrap.
//
// Returns the result of `p`, after trailing whitespace has been consumed.
//
// ```koka
// fun example()
//   "67   \n".slice.parse {
//     with lex
//     pint()
//   } .println
//   // ^ ParseOk(67, at 1:1, rest="")
// ```
pub fun lex(p: parser<e, a>): <parse|e> a
    val x = p()
    whitespace0()
    x

// Parses an exact string and consumes any whitespace that follows it.
//
// This is the lexeme version of `pstring`, and is intended for keywords,
// operators and punctuation. It fails if the input does not begin with `s`.
//
// - `s`: the literal string to match.
//
// Returns the matched string.
//
// ```koka
// fun example()
//   token("let")
//   val name = p-name()
//   token("=")
//   val expr = p-expr()
//   Let(name, expr)
//   // "let    x     =    <expr>\n...rest" -> ParseOk(Let("x", <expr>), rest="...rest")
// ```
pub fun token(s: string) : parse string
    with lex
    satisfy-fail(s.show) fn(slice)
        val n = s.count
        if slice.take(n).string == s then Just((s, slice.drop(n))) else Nothing

// Runs `p` on `input0` with bounded backtracking and farthest-error
// reporting.
//
// This is an alternative to the `parse` handler of `std/text/parse`. It
// handles the same `parse` effect, so every combinator of that module
// (`many`, `sep-by`, `token`, ...) works with it unchanged.
//
// It differs from the standard handler in the two places marked `todo` there:
//
// - `pick` is bounded by `max-lookahead`. When the `True` branch fails after
//   consuming more than `max-lookahead` characters, the `False` branch is not
//   tried and the error of the `True` branch is returned. Backtracking then
//   never re-scans more than `max-lookahead` characters per `pick`, at the
//   cost of rejecting inputs that need deeper lookahead. Raise the limit for
//   such grammars; `0` backtracks only when the `True` branch consumed
//   nothing.
// - When both branches of a `pick` fail, the error that consumed the most
//   input is returned instead of the first one, so the reported `rest` is the
//   position the parser got closest to.
//
// - `input0`: the input to parse.
// - `p`: the parser to run.
// - `max-lookahead`: how many characters a failing branch may consume before
//   backtracking is abandoned.
//
// Returns `ParseOk` with the result and the unconsumed input, or the farthest
// `ParseError`.
//
// ```koka
// fun example()
//   "let x".slice.parse-bounded {
//     token("let")
//     token("=")
//   }.println
//   // ^ ParseError("=", rest="x")
// ```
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

// Returns the error that consumed the most input, or `err1` if they tie.
fun pick/farthest(err1 : parse-error<a>, err2 : parse-error<a>) : parse-error<a>
  match (err1, err2)
    (ParseError(_, rest1), ParseError(_, rest2)) | rest2.count < rest1.count -> err2
    _ -> err1

// Run the parser on the input, converting `ParseError<a>` into an `either<string, a>`
pub fun parser/run(input: string, parser: parser<e, a>): e either<string, a>
  input.slice.parse(parser).either

// Flatten the double maybe stack after mapping the function a.k.a. monadic
// bind.
//
// ```koka
// fun example() : fetch report
//   with name  <- db.get-name(id).flatmap
//                 // get-name : (db : db, id : id) -> fetch maybe<name>
//   with dept  <- db.get-dept(name).flatmap
//                 // get-dept(db : db, name : name) -> fetch maybe<departement>
//   with sales <- db.get-dept-sales(dept).flatmap
//                 // get-dept-sales(db : db, dept : departement) -> fetch maybe<list<sale-info>>
//   val record = Record(dept, sales)
//   Report(name, record)
// ```
pub fun maybe/flatmap(ma : maybe<a>, f : a -> e maybe<b>) : e maybe<b>
    ma.map(f).flatten

// Lift a 2-function over maybe, a.k.a. zipwith.
pub fun maybe/map2(ma : maybe<a>, mb : maybe<b>, f : (a, b) -> e c) : e maybe<c>
    match ma
        Just(a) -> match mb
            Just(b) -> Just(f(a, b))
            _ -> Nothing
        _ -> Nothing

// Zip 2 maybes with a 2-function.
pub fun maybe/zipwith(ma : maybe<a>, mb : maybe<b>, f : (a, b) -> e c) : e maybe<c>
    map2(ma, mb, f)

// Zip 2 maybes over Tuple2, defined in term of `zipwith` and `(_, _)`
pub fun maybe/zip(ma : maybe<a>, mb : maybe<b>) : maybe<(a, b)>
    map2(ma, mb, (_, _))

// Zip 2 maybes over Tuple2, but returning `maybe2<a, b>` instead of
// `maybe<(a, b)>`.
pub fun maybe2/zip(ma : maybe<a>, mb : maybe<b>) : maybe2<a, b>
    match ma
        Just(a) -> match mb
            Just(b) -> Just2(a, b)
            _ -> Nothing2
        _ -> Nothing2

// Does the element satisfy the predicate?
// Returns False if Nothing
pub fun maybe/any(ma: maybe<a>, pred: a -> e bool): e bool
    ma.maybe(False, pred)

// Does the element satisfy the predicate?
// Returns True if Nothing
pub fun maybe/all(ma: maybe<a>, pred: a -> e bool): e bool
    ma.maybe(True, pred)

// Alias for `list/zipwith`.
pub fun list/map2(xs : list<a>, ys : list<b>, f : (a, b) -> e c) : e list<c>
    zipwith(xs, ys, f)

// Map the function over the list and pincking only the Just values.
//
// ```koka
// fun example()
//   fun f(x : int) if x.is-even then Just(x * 2)  else Nothing
//   fun g(x : int) if x > 6     then Just(10 - x) else Nothing
//   list(1, 10).map-maybe(f).println // prints: [4,8,12,16,20]
//   list(1, 10).map-maybe(g).println // prints: [3,2,1,0]
// ```
pub fun list/map-maybe(xs: list<a>, f: a -> e maybe<b>): e list<b>
    match xs
        Nil -> Nil
        Cons(x, xx) -> match f(x)
            Just(b) -> Cons(b, xx.map-maybe(f))
            Nothing -> xx.map-maybe(f)

// Map the function over the list and keep only the Just values.
//
// This is the fold-based counterpart of `list/map-maybe`. It has the same
// behaviour and returns the same result.
//
// ```koka
// fun example()
//   fun f(x : int) if x.is-even then Just(x * 2) else Nothing
//   list(1, 10).map-maybe'(f).println // prints: [4,8,12,16,20]
// ```
pub fun list/map-maybe'(xs : list<a>, f : a -> e maybe<b>) : e list<b>
    xs.foldr(Nil) fn(x, z) f(x).maybe(z) fn(b) Cons(b, z)

// Do the action `a` and discard the result, then do `b` returning the result.
//
// ```koka
// fun greet() "Hello, World!".println
// fun throw-up() throw("up")
// fun example()
//   val action = greet.and-then(throw-up)
//   action()
// ```
pub fun and-then(a: () -> e a, b: () -> e b): (() -> e b)
  fn()
    a()
    b()

// Perform `action` repeatedly forever. Causes the divergence effect.
//
// ```koka
// fun example()
//   forever
//     "echo> ".print
//     val line = readline()
//     line.println
// ```
pub fun forever(action: () -> <div|e> ()): <div|e> ()
  while { True }
    action()

