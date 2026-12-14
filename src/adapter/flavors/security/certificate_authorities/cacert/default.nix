{ cymenixos, ... }:
let
  inherit (cymenixos.packages) cacert;
  inherit (cymenixos) adapter ports;
  bundle_paths = [
    "/etc/ssl/certs/ca-certificates.crt"
    "/etc/ssl/certs/ca-bundle.crt"
    "/etc/pki/tls/certs/ca-bundle.crt"
  ];
in
adapter {
  port = ports.flavors.security.certificate_authorities;
  name = "cacert";
  kernel_interfaces = [ "linux" ];
  realizations = [ "root" ];
  required_realizations = [ "root" ];
  implementation =
    { node, ... }:
    let
      authorities = cacert.override { blacklist = node.exclusions; };
      bundle_file = path: {
        inherit path;
        source = "${authorities}/etc/ssl/certs/ca-bundle.crt";
      };
      bundle_files = map bundle_file bundle_paths;
      trust_source = {
        path = "/etc/ssl/trust-source";
        source = "${authorities.p11kit}/etc/ssl/trust-source";
      };
    in
    {
      interface.realization.root = [
        {
          configuration_files = bundle_files ++ [ trust_source ];
        }
      ];
    };
}
