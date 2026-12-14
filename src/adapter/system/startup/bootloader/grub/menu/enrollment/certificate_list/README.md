# Certificate list

The signature list of EFI of the certificates the enrollment receives as `files`, each converted by
`cert-to-efi-sig-list` of efitools with the identifier of its `owner` and appended in their order,
named `<list_name>.esl`. The enrollment builds the lists of the certificates of `db`, of the
exchange keys of `KEK` and of the platform key of `PK` with it.
