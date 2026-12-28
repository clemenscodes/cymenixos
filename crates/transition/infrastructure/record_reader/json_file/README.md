# transition_infrastructure_record_reader_json_file

The adapter of the port `record_reader` that reads the records of a generation from its files of
JSON. The application names a record without its format, such as `<generation>/boot`, and the
adapter adds `.json`, both where it reads a record and where it names the file of a record through
`record_file`: `configuration.json`, `accounts.json`, `groups.json`, `boot.json` and `manifest.json`, and
the record of the flavors of a machine generation, `flavors.json`, such as
`{"default_flavor": "desktop", "flavors": ["desktop", "gaming"]}`, where a default flavor that is
none of the flavors is an error. The file `configuration.json` is a list of entries, every entry
with its `path` and its `kind`: a `link` with its `target`, a `file` with its `source`, its `mode`
and, optionally, its `capabilities`, a `directory` with its `mode`, or a `mirror` with its
`source`. A mode is written as octal text, such as `0644` or `4755`, capabilities as
`cap_from_text` of libcap reads them, such as `cap_sys_nice+ep`, absent or `null` where a file has
none, and a field the format does not know is an error. The file `boot.json` states the `kernel`,
the `initramfs` and the `parameters` of a flavor, the `menu` of its bootloader with its `path`, its
`header` and its `entry_template`, and its `firmware`, absent or `null` where no flavor starts
through the firmware, and otherwise a structure of its own with all three of its `entry_template`,
its `flavors`, a map from every flavor the firmware starts to the byte of its entries `Boot####`,
such as `{"eac": 195}`, and the `list_path` of the list of firmware generations, and the boot
`files` with their `directory` and the `mount_point` of their volume, and a field it does not know is an error
as well. The record
`manifest.json` states its `instances`, its `grants` and its `homes`, and the reader reads all
three in one step. Every instance states the `instance_path`
of a node, such as `flavors.console.startup.kernel`, the name of its adapter, its digest and its
costs. Every grant states its `principal`, its
`variant`, `account` or `service_account`, and its `name`, the `resource_name` and the `kind_name`
it reaches, its `actions`, the `condition_description` and the `role_name` where it has them, and
the `mechanisms` that realize it, and a field the format does not know is an error. `homes` maps
the name of every account to every managed path of its home, each an entry in the format of
`configuration.json`, so an entry that format refuses, such as a mode that is no octal text, is an
error of the manifest.
