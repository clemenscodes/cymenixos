# transition_core_storage_report

What a walk of the storage found, before it changes anything: the `StorageReport`, an entry for
every layer it reported, each a `ReportEntry` with its `Subject`, such as `pool system disk target`,
the serial of the disk the layer lives on and its report of `transition_core_storage_layer`.

The report judges itself, the `ReportVerdict`: a `Contradiction` where a layer has something else
than the declaration states and no consent covers its disk, else a `Migration` where a layer waits
for one, else a `Change` where a layer is missing or incomplete or a disk is overwritten with its
consent, and an `Agreement` where every layer is there. It names every disk whose layers
contradict, so the command line can show what is on them and ask the account for consent, and every
disk it overwrites with consent, each once and in the order of the walk.
