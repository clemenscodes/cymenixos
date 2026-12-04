# Plan

The family of the executor of plans, the request `cymenixos plan` of the command line `cymenixos`,
which `crates/transition` builds. A plan is a file of JSON whose first line may name `cymenixos
plan` as its interpreter, so a plan is an executable of its own: the init of an initramfs, a stage
of a service manager or the run of a service.
