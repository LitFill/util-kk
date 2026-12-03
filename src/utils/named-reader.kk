// Named reader effect.
//
// Every handler is a first-class value, so two environments of the same type
// can be read in one scope and passed to a function that takes both:
//
//   with r1 <- named-reader/run("hello")
//   with r2 <- named-reader/run("world")
//   read-both(r1, r2)
module named-reader

// A named reader effect. Operations are performed on a handler value
// (ev of reader), not on the implicit row.
named effect reader<a>
    fun ask() : a

// The value of `f(env)`.
pub fun asks(r, f)
    f(r.ask)

// Create a reader holding `env` and run `action` with it.
pub fun run(env, action)
    with r <- named handler
        fun ask() env
    action(r)

// Like `run`, but the environment is built by `mk` on each `ask`.
pub fun run-by(mk, action)
    with r <- named handler
        fun ask() mk()
    action(r)
