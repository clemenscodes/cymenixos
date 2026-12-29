{
  config,
  pkgs,
  lib,
  ...
}:

{
  config = lib.mkIf (config.boot.initrd.enable && config.boot.initrd.systemd.enable) {
    boot.initrd.systemd.contents = lib.mkIf (!config.boot.loader.supportsInitrdSecrets) (
      lib.mapAttrs' (
        dest: source:
        lib.nameValuePair "/.initrd-secrets/${dest}" { source = if source == null then dest else source; }
      ) config.boot.initrd.secrets
    );

    boot.initrd.systemd.services.initrd-nixos-copy-secrets =
      lib.mkIf (config.boot.initrd.secrets != { })
        {
          description = "Copy secrets into place";
          wantedBy = [ "sysinit.target" ];
          before = [
            "cryptsetup-pre.target"
            "shutdown.target"
          ];
          conflicts = [ "shutdown.target" ];
          unitConfig.DefaultDependencies = false;

          script = ''
            for secret in $(cd /.initrd-secrets; find . -type f -o -type l); do
              mkdir -p "$(dirname "/$secret")"
              cp "/.initrd-secrets/$secret" "/$secret"
            done
          '';

          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
        };
    boot.initrd.systemd.extraBin.find = "${pkgs.findutils}/bin/find";
  };
}
