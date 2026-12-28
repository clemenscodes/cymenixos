# transition_infrastructure_storage_report_sink_standard_output

The adapter of the port `report_sink` that prints the report of the storage to the standard
output, every line a log line of `cymenixos`. An entry of the storage report is `cymenixos: <report>
<subject>`, such as `cymenixos: missing system/vault luks`; a loss is a line
`cymenixos: overwrite <serial>: <content>` for every content the disk would lose; and every other
text is `cymenixos: <text>`.
