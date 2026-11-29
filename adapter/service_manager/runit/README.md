# Runit

The adapter `runit` of the port `services.service_manager`. Its stages are plans: stage 1 follows
every start step, stage 2 hands off to `runsvdir` over `/etc/service`, and stage 3 ends. Every
service is a directory whose `run` is a plan that hands off to the invocation of the service, and
whose `supervise` is a link into `/run/runit`, so the store stays read only. It contributes the
links `/etc/runit` and `/etc/service` to the generation, and a step for the directory of every
supervision, and its first process is `runit`.
