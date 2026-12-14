{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    filter
    head
    length
    ;
  inherit (cymenixos) type;
  cacert =
    cymenixos.tree.nodes."flavors/security/certificate_authorities".adapters.cacert;
  implementation_for =
    exclusions:
    cacert.implementation {
      node = { inherit exclusions; };
      settings = { };
    };
  root_work_for =
    exclusions: head (implementation_for exclusions).interface.realization.root;
  yielded = implementation_for [ ];
  root_work = root_work_for [ ];
  entry_path = entry: entry.path;
  bundle_source = work: (head work.configuration_files).source;
  bundle_names = map (file: baseNameOf file.source) (
    filter (
      file: file.path != "/etc/ssl/trust-source"
    ) root_work.configuration_files
  );
in
[
  {
    name = "the certificate authorities of cacert declare no settings of their own";
    outcome = cacert.settings.fields;
    expectation = { };
  }
  {
    name = "an empty value conforms to the settings of cacert";
    outcome = type.errors {
      type = cacert.settings;
      value = { };
    };
    expectation = [ ];
  }
  {
    name = "cacert offers its realization in the channel root alone";
    outcome = attrNames yielded.interface.realization;
    expectation = [ "root" ];
  }
  {
    name = "cacert places the bundle at the three paths of the tools and the trust source";
    outcome = map entry_path root_work.configuration_files;
    expectation = [
      "/etc/ssl/certs/ca-certificates.crt"
      "/etc/ssl/certs/ca-bundle.crt"
      "/etc/pki/tls/certs/ca-bundle.crt"
      "/etc/ssl/trust-source"
    ];
  }
  {
    name = "every path of the bundle links the file ca-bundle.crt";
    outcome = bundle_names;
    expectation = [
      "ca-bundle.crt"
      "ca-bundle.crt"
      "ca-bundle.crt"
    ];
  }
  {
    name = "cacert places no more than four files";
    outcome = length root_work.configuration_files;
    expectation = 4;
  }
  {
    name = "an excluded authority yields another bundle than the full set";
    outcome =
      bundle_source (root_work_for [ "Comodo AAA Services root" ])
      != bundle_source root_work;
    expectation = true;
  }
]
