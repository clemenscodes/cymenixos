# transition_core_storage_size

The size of a partition. A size is either an amount, a count of bytes written as digits and one
of the units `K`, `M`, `G` or `T` in powers of 1024, such as `256M` for 256 MiB, or a share, a
percentage above 0 and at most 100 with an optional decimal part, such as `50%` or `33.3%`, of the
space the partitions before it leave free. The quantity of bytes is shown in the largest binary
unit it reaches, such as `40 GiB`. Any other text is an error that names the text.
