# transition_infrastructure_storage_signature_eraser_wipefs

The adapter of the port `signature_eraser` that erases every signature of a device with
`wipefs --all --quiet`, so that no file system, partition table or header of an encryption is
left for a probe to find. A program that ends with an error yields an error with its invocation,
its status and its standard error.
