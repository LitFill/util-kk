// Pick exactly one of the two exit modules; they are alternatives, not
// layers. Importing both makes exit ambiguous in an open effect row
// ("Type exit is ambiguous").
module exit

pub effect exit
    final ctl exit(): a

pub fun exiting(action: () -> <exit|e> ()): e ()
    with final ctl exit() ()
    action()
