# transition_core_storage_layer

The decisions about one layer of the storage of a machine, such as a partition table, the
encryption of a partition, a subpool, a volume or a file system, as the command line walks them
from the disks down to the mount points.

A probe of a layer ends with a `finding`: its `Presence`, its `Absence`, its `Incompleteness`, a
`Migration` its adapter can perform in place, or a `Contradiction`, the layer has something else.
The `phase` says what the walk does: `Inspection` changes nothing, `Creation` creates what is
missing, and `Migration` performs the migrations. The `consent` of a disk is `Overwrite` only where
the account confirmed to overwrite exactly that disk, and `Refusal` otherwise.

The `SettlementRule`, a domain service, decides for every layer: first, from the state of its
parent and the phase, whether it is probed at all, the `Approach`, since a layer below a fresh
layer has nothing yet and a layer below a contradiction cannot be reached; then, from the finding,
the `Settlement`: the `action` the walk takes, the `state` the layer has after it, and the `report`
the walk prints. The `migration_admission` of a layer is `Refusal` where the walk cannot migrate it
in place, such as an encryption whose content states no shrinkage, and a migration its probe
finds there is a contradiction, so a probe reports what it finds and never decides which content
can move. A contradiction is overwritten only with the consent of its disk and only while the
storage is created, so no layer is ever destroyed as a side effect, and a migration happens only
while the storage migrates. A layer that keeps its content while its parent grew follows its
`growth_mode`: it grows through its own program, defers its growth to its opening, as an encryption
does, or has nothing to grow.

The `Combination`, a domain service, joins the states of the copies of a partition on the disks of
its pool into one, so a partition is fresh only where every table is fresh, and unknown where one
disk contradicts.
