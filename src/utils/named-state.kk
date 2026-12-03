// Named state effect.
//
// Unlike the state module, which has one implicit handler per scope, every
// handler here is a first-class value. Bind two handlers of the same effect
// type in one scope and pass them to functions that could not otherwise tell
// them apart:
//
//   with xs <- named-state/run([], ...)
//   with n  <- named-state/run(0,  ...)
//
// The forall on run and the scope row on ev stop a handler from outliving
// the with that created it.
module named-state

// A named state effect. Operations are performed on a handler value
// (ev of state), not on the implicit row, so several independent cells of
// the same type can coexist.
named scoped effect state<s::S, a::V>
    fun get() : a
    fun set(x : a) : ()

// Run `f` against one cell and store its result.
pub fun modify(st : ev<state<s, a>>, f : (a) -> <div, state<s, a>|e> a) : <div, state<s, a>|e> ()
    val old = st.get
    val new = old.f
    st.set(new)

// The value of `f(state)`.
pub fun gets(st : ev<state<s, a>>, f : (a) -> <div, state<s, a>|e> b) : <div, state<s, a>|e> b
    f(st.get)

// Replace the cell with `new` and return the old value.
pub fun swap(st : ev<state<s, a>>, new : a) : <div, state<s, a>|e> a
    val old = st.get
    st.set(new)
    old

// Apply `f`, store the result, and return it.
pub fun update(st : ev<state<s, a>>, f : (a) -> <div, state<s, a>|e> a) : <div, state<s, a>|e> a
    modify(st, f)
    st.get

// Run `action` and restore the cell afterwards.
pub fun local(st : ev<state<s, a>>, action : () -> <div, state<s, a>|e> b) : <div, state<s, a>|e> b
    val saved = st.get
    val r = action()
    st.set(saved)
    r

// Run `action` with `f` applied first; the change ends with `action`.
pub fun modified(st : ev<state<s, a>>, f : (a) -> <div, state<s, a>|e> a, action : () -> <div, state<s, a>|e> b) : <div, state<s, a>|e> b
    with local(st)
    modify(st, f)
    action()

// Run `action` against a part of the state. `getter` projects the part,
// `setter` writes it back. The part is written back after `action`, so the
// inner state is not visible to `action` itself.
pub fun zoom<outer, inner>(
    st     : ev<state<s, outer>>,
    getter : (outer) -> <div, state<s, outer>|e> inner,
    setter : (outer, inner) -> <div, state<s, outer>|e> outer,
    action : () -> <div, state<s, outer>|e> c
) : <div, state<s, outer>|e> c
    val outer = named-state/get(st)
    val inner = getter(outer)
    val r = action()
    named-state/set(st, setter(outer, inner))
    r

// Create a cell holding `initial` and run `action` with it. Returns the
// result and the final value.
pub fun run(initial : a, action : forall<s> ev<state<s, a>> -> <scope<s>|e> b) : e (b, a)
    var s := initial
    with st <- named handler
        fun get() s
        fun set(new) s := new
    val b = action(st)
    (b, s)

// Like `run`, but returns only the result.
pub fun handle-state(initial : a, action : forall<s> ev<state<s, a>> -> <scope<s>|e> b) : e b
    run(initial, action).fst

// Like `run`, but returns only the final value.
pub fun exec(initial : a, action : forall<s> ev<state<s, a>> -> <scope<s>|e> ()) : e a
    run(initial, action).snd

// The next counter value; the counter increases by one.
pub fun fresh(st : ev<state<s, int>>) : <div, state<s, int>|e> int
    val n = st.get
    st.set(n + 1)
    n

// Run `action` when `p(state)` is `True`.
pub fun when(st : ev<state<s, a>>, p : (a) -> <div, state<s, a>|e> bool, action : () -> <div, state<s, a>|e> ()) : <div, state<s, a>|e> ()
    if p(st.get) then action()

// Run `action` while `p(state)` is `True`.
pub fun while(st : ev<state<s, a>>, p : (a) -> <div, state<s, a>|e> bool, action : () -> <div, state<s, a>|e> ()) : <div, state<s, a>|e> ()
    while { p(st.get) }
        action()