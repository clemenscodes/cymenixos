# Cacert

The adapter `cacert` of the port `flavors.(flavor).security.certificate_authorities`: the
certificate authorities of Mozilla, as the package `cacert` of nixpkgs bundles them, which every
program of the machine trusts. It writes the bundle to `/etc/ssl/certs/ca-certificates.crt`,
where OpenSSL, GnuTLS, Go and Nix look for it, and to `/etc/ssl/certs/ca-bundle.crt` and
`/etc/pki/tls/certs/ca-bundle.crt`, the paths older and Fedora programs read, and it writes the
same authorities as the trust source of p11-kit to `/etc/ssl/trust-source`. The bundle leaves
out every authority the `exclusions` of the port name. It offers these files as its realization in
the channel `root` of the interface `linux`.
