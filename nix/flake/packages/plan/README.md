# Plan

The program `cymenixos-plan`, the executor of plans, built from the crates of the family `plan`
as a pure package. Its build runs every test of the workspace through nextest. A plan is a file of
JSON, whose first line may name the program as its interpreter, so a plan is an executable of its
own: the init of an initramfs, a stage of a service manager or the run of a service.
