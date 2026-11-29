# Runit

The adapter `runit` of the port `services.service_manager`. Its stages are plans: stage 1 follows
every start step, stage 2 hands off to `runsvdir` over `/run/runit/service`, and stage 3 ends.
Every service is a directory whose `run` is a plan that hands off to the invocation of the
service, and whose `supervise` is a link into `/run/runit`, so the store stays read only. It
contributes the link `/etc/runit` and a managed link below `/run/runit/service` for every service
to the generation, so a switch adds, replaces and removes services and `runsvdir` follows, and a
step for the directory of every supervision on every activation. Its first process is `runit`.
