// Pick exactly one of the two exit modules; they are alternatives, not
// layers. Importing both makes exit ambiguous in an open effect row
// ("Type exit is ambiguous") and exits ambiguous at the call site
// ("identifier exits cannot be resolved").
module exit-int

pub effect exit
    final ctl exit(code : int): a

// Run action with an exit handler. exit(n) ends the process with code n at
// once: the handler calls the platform exit, so nothing after the call runs
// and no cleanup happens. exits is therefore not a scope.
pub fun exits(action: () -> <exit|e> ()): e ()
    with final ctl exit(code)
        set-exit-code(code)
    action()

// The C definition terminates the process. The JavaScript definition does the
// same under Node and throws where there is no process to exit.
extern set-exit-code(code: int): ()
    c inline "(exit(kk_integer_clamp32(#1,kk_context())), kk_Unit)"
    js inline "(typeof process !== 'undefined' ? process.exit(#1) : (function(){ throw new Error('exit: ' + #1); })())"