# Verification

`platform-update <list> <certificate> <update>` ends with an error unless the update contains exactly the EFI signature
list of the platform key and the key of that certificate signed it.

The signature in the header is `SignedData` of PKCS#7 without the `ContentInfo` around it, as `sign-efi-sig-list`
writes it and as firmware of AMI accepts it.
