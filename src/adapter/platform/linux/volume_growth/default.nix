{ cymenixos }:
let
  inherit (builtins) concatStringsSep head tail;
  inherit (cymenixos) contribution packages ports;
  inherit (packages)
    coreutils
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib) escapeShellArg escapeShellArgs;
  status = cymenixos.storage.growth_status;
  layer_text = layer: escapeShellArgs ([ layer.tool ] ++ layer.arguments);
  record_directory = "/run/cymenixos/volume_growth";
  chain_program =
    { name, layers }:
    let
      first_layer = head layers;
      upper_layers = concatStringsSep "\n" (map layer_text (tail layers));
    in
    writeShellApplication {
      name = "volume-chain-${name}";
      runtimeInputs = [ coreutils ];
      text = ''
        record=${escapeShellArg "${record_directory}/${name}"}
        if [ ! -e "$record" ]; then
          if ${layer_text first_layer}; then
            growth_status=0
          else
            growth_status=$?
          fi
          if [ "$growth_status" -ne 0 ]; then
            exit "$growth_status"
          fi
          install -D --mode=0600 /dev/null "$record"
        fi
        ${upper_layers}
        rm "$record"
      '';
    };
  growth_program =
    {
      name,
      chain,
      sources,
    }:
    writeShellApplication {
      name = "volume-growth-${name}";
      runtimeInputs = [
        coreutils
        util-linux
      ];
      text = ''
        mount_point="$1"
        if ! source=$(
          findmnt --noheadings --first-only --nofsroot --output SOURCE --target "$mount_point"
        ); then
          exit ${toString status.standstill}
        fi
        source_path=$(readlink --canonicalize-missing "$source")
        sources=(${escapeShellArgs sources})
        for candidate in "''${sources[@]}"; do
          candidate_path=$(readlink --canonicalize-missing "$candidate")
          if [ "$source" = "$candidate" ] || [ "$source_path" = "$candidate_path" ]; then
            exec ${chain}/bin/volume-chain-${name}
          fi
        done
        exit ${toString status.standstill}
      '';
    };
  measure_texts = {
    device = device: ''
      available_bytes=""
      if mount_point=$(
        findmnt --noheadings --first-only --output TARGET --source ${escapeShellArg device}
      ); then
        available_bytes=$(df --output=avail --block-size=1 "$mount_point" | tail --lines 1)
      fi
    '';
    program = program: ''
      available_bytes=$(${program})
    '';
  };
  measure_text =
    measure:
    if measure ? device then
      measure_texts.device measure.device
    else
      measure_texts.program measure.program;
  reserve_program =
    {
      name,
      chain,
      reserve,
      measure,
    }:
    writeShellApplication {
      name = "volume-reserve-${name}";
      runtimeInputs = [
        coreutils
        util-linux
      ];
      text = ''
        reserve_bytes=$(numfmt --from=iec ${escapeShellArg reserve})
        standstill_status=${toString status.standstill}
        while true; do
          ${measure_text measure}available_bytes=$(tr --delete ' ' <<< "$available_bytes")
          if [ -n "$available_bytes" ] && [ "$available_bytes" -lt "$reserve_bytes" ]; then
            if ${chain}/bin/volume-chain-${name}; then
              growth_status=0
            else
              growth_status=$?
            fi
            if [ "$growth_status" -ne 0 ] && [ "$growth_status" -ne "$standstill_status" ]; then
              echo "error: volume-reserve-${name}: growth status $growth_status" >&2
            fi
          fi
          sleep 60
        done
      '';
    };
  growth_contributions =
    {
      name,
      layers,
      sources,
      reserve,
      measure,
    }:
    let
      chain = chain_program { inherit name layers; };
      growth = growth_program { inherit name chain sources; };
      reserve_service = reserve_program {
        inherit
          name
          chain
          reserve
          measure
          ;
      };
      service_name = "volume-reserve-${name}";
      service = {
        name = service_name;
        log.name = service_name;
        invocation =
          cymenixos.process.invocation "${reserve_service}/bin/${service_name}"
            [ ];
      };
    in
    [
      (contribution ports.system.startup.bootloader {
        growths = [ "${growth}/bin/volume-growth-${name}" ];
      })
      (contribution ports.flavors.startup.init { services = [ service ]; })
    ];
in
{
  receivers = [
    ports.system.startup.bootloader
    ports.flavors.startup.init
  ];
  contributions = growth_contributions;
}
