# Early programs of cryptsetup

The part `early_programs` of the adapter `cryptsetup`: `cryptsetup` for an image that starts without
the store, linked statically against musl through `early_program` of the platform, with the
cryptography of the kernel as its backend instead of OpenSSL, so the image contains no C library and
no shared library and the flash retains room for it.
