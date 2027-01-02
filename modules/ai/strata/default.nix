{
  inputs,
  pkgs,
  lib,
  ...
}: {
  config,
  system,
  ...
}: let
  cfg = config.modules.ai;
  inherit (config.modules.boot.impermanence) persistPath;

  cudaPkgs = import inputs.nixpkgs {
    inherit system;
    config = {
      cudaSupport = true;
      allowUnfree = true;
    };
  };

  qwen4 = lib.hasPrefix "GSQ-RCO-" cfg.strata.model;
  strata = cudaPkgs.callPackage ./package.nix {
    inherit (cfg.strata) cudaArchitectures;
    geometry =
      if qwen4
      then "q4_lite"
      else "flash_next";
  };
  share = "${strata}/share/strata";
  terminal = "${share}/terminal";
  strataVision = cudaPkgs.callPackage ./vision.nix {
    inherit strata;
    inherit (cfg.strata) cudaArchitectures;
  };
  vision = cfg.strata.vision.enable;

  coder = cfg.strata.model == "IQ1_M";
  hf =
    if qwen4
    then "https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF/resolve/fb2076cf859b596140ca665b2f51b4d5ed91568d"
    else if coder
    then "https://huggingface.co/ISTA-DASLab/Qwen3.8-Flash-Next-GSQ-RCO-Coder-GGUF/resolve/main"
    else "https://huggingface.co/ISTA-DASLab/Qwen3.8-Flash-Next-GSQ-RCO-GGUF/resolve/main";
  tag =
    if qwen4
    then "Qwen4-35B-A3B-${cfg.strata.model}"
    else lib.optionalString coder "coder-" + cfg.strata.model;
  dataDir = cfg.strata.dataDir;
  modelsDir = "${dataDir}/models/${tag}";
  packDir = "${dataDir}/packs/${lib.toLower tag}";
  mtpDir =
    if qwen4
    then "${packDir}-mtp"
    else "${dataDir}/mtp";
  mmprojName =
    if qwen4
    then "mmproj-Qwen4-35B-A3B-BF16.gguf"
    else "mmproj-Qwen3.8-Flash-Next-BF16.gguf";
  mmproj = "${dataDir}/models/${mmprojName}";
  shardName = i:
    if qwen4
    then "${tag}-0000${toString i}-of-00002.gguf"
    else "Qwen3.8-Flash-Next-GSQ-RCO-${cfg.strata.model}-0000${toString i}-of-00002.gguf";
  shard = i: "${modelsDir}/${shardName i}";
  ngramName = "Qwen4-35B-A3B-ngram-Q8_0.gguf";
  ngram = "${dataDir}/models/${ngramName}";
  profile =
    if qwen4
    then "${packDir}-profile.bin"
    else "${terminal}/data/${
      if coder
      then "expert-profile-coder.bin"
      else "expert-profile.bin"
    }";
  ctx = cfg.strata.context;

  qwen4Config = lib.optionalAttrs qwen4 {
    arch = "qwen4exp_q4_lite";
    qwen4_mtp = "${mtpDir}/rt";
    qwen4_mtp_mode = "on";
    qwen4_mtp_spec = 3;
  };

  engineConfig =
    qwen4Config
    // {
      exe = "${share}/engine/strata";
      args =
        [
          "--pack"
          packDir
          "--native"
          (shard 1)
          "--ple-gguf"
          (shard 2)
          "--expert-profile"
          profile
          "--expert-cache"
          "auto"
          "--prefill"
          "auto"
          "--max-context"
          (toString ctx)
        ]
        ++ lib.optionals (!qwen4) ["--spec" "4" "--spec-min-p" "0.5" "--mtp" "${mtpDir}/rt"]
        ++ lib.optionals (ctx > 8192) ["--kv" cfg.strata.kv]
        ++ lib.optionals (!qwen4 && ctx >= 65536 && cfg.strata.kv != "k8v4") ["--kv-resident" "32768"]
        ++ lib.optionals vision ["--vision"]
        ++ lib.optionals (cfg.strata.vramReserveMiB != null) ["--vram-reserve-mib" (toString cfg.strata.vramReserveMiB)]
        ++ cfg.strata.extraArgs;
      cwd = dataDir;
      tokenizer = "${packDir}/tokenizer";
      model_name = "${
        if qwen4
        then "qwen4-35b-a3b"
        else if coder
        then "qwen3.8-flash-next-coder"
        else "qwen3.8-flash-next"
      }-${lib.toLower cfg.strata.model}";
      log = "${dataDir}/strata-${lib.toLower tag}.log";
      lib_dirs = [];
      port = cfg.strata.port;
      host = cfg.strata.host;
      gpu = cfg.strata.gpu;
      layer_split = cfg.strata.layerSplit;
      gpus_asked = true;
      vision =
        if vision
        then {
          exe = lib.getExe strataVision;
          model = shard 1;
          gpu = true;
          max_tokens = 1024;
          inherit mmproj;
        }
        else null;
    };
  engineConfigFile = pkgs.writeText "strata-${lib.toLower tag}.json" (builtins.toJSON engineConfig);

  preparation = ''
    if [ ! -e ${packDir}/native_experts.txt ] || [ ! -e ${packDir}/tokenizer/vocab.json ]; then
      "$py" "$tools/iq_pack.py" --gguf ${shard 1} --out ${packDir}
    fi
    if [ ! -e ${mtpDir}/rt/experts.bin ]; then
      "$py" "$tools/mtp_fetch.py" fetch --out ${mtpDir}
      "$py" "$tools/mtp_pack.py" --src ${mtpDir} --experts q2_0 --out ${mtpDir}/mtp-q2_0.gguf
      "$py" "$tools/mtp_rt.py" --gguf ${mtpDir}/mtp-q2_0.gguf --out ${mtpDir}/rt
    fi
  '';
  qwen4Preparation = ''
    if [ ! -e ${packDir}/native_experts.txt ] || [ ! -e ${packDir}/tokenizer/vocab.json ]; then
      "$py" "$tools/iq_pack.py" --gguf ${shard 1} --out ${packDir} --compat-bf16 --direct-native
    fi
    if [ ! -e ${mtpDir}/rt/dense.bin ]; then
      "$py" "$tools/qwen4_mtp_rt.py" --gguf ${shard 1} --out ${mtpDir}/rt --experts native
    fi
    if [ ! -e ${profile} ]; then
      PYTHONPATH=${terminal} "$py" -c \
        'import sys; from strata_control.qwen4_family import write_uniform_profile; write_uniform_profile(sys.argv[1])' \
        ${profile}
    fi
  '';

  prepare = pkgs.writeShellApplication {
    name = "strata-prepare";
    runtimeInputs = [pkgs.curl pkgs.coreutils];
    text = ''
      py=${strata}/bin/strata-python
      tools=${terminal}/tools
      mkdir -p ${modelsDir} ${mtpDir}
      download() {
        [ -e "$2.done" ] && return
        echo "downloading $(basename "$2") ..."
        curl -fL --retry 10 --retry-all-errors -C - -o "$2.part" "$1"
        mv "$2.part" "$2"
        date '+%Y-%m-%d %H:%M' > "$2.done"
      }
      ${
        if qwen4
        then ''
          download ${hf}/${shardName 1} ${shard 1}
          download ${hf}/ngram/${ngramName} ${ngram}
          ln -sfn ${ngram} ${shard 2}
        ''
        else ''
          download ${hf}/${cfg.strata.model}/${shardName 1} ${shard 1}
          download ${hf}/${cfg.strata.model}/${shardName 2} ${shard 2}
        ''
      }
      ${lib.optionalString vision "download ${hf}/${mmprojName} ${mmproj}"}
      ${
        if qwen4
        then qwen4Preparation
        else preparation
      }
      [ -e ${mtpDir}/rt/draft_vocab.bin ] || install -m644 ${terminal}/data/draft_vocab.bin ${mtpDir}/rt/draft_vocab.bin
    '';
  };

  serviceUser = cfg.strata.user;
  serviceAccount = config.users.users.${serviceUser};
  launcherPresence = cfg.strata.launcher != [];
  installConfig = "${pkgs.coreutils}/bin/install -m644 ${engineConfigFile} ${cfg.strata.dataDir}/strata.json";
  serverCommand = "${strata}/bin/strata-python ${terminal}/serve/server.py --engine strata --config ${cfg.strata.dataDir}/strata.json --port ${toString cfg.strata.port}";
  accountCommand = lib.escapeShellArgs [
    "${pkgs.util-linux}/bin/setpriv"
    "--reuid=${serviceUser}"
    "--regid=${serviceAccount.group}"
    "--init-groups"
    "--inh-caps=-all"
  ];
in {
  options = {
    modules = {
      ai = {
        strata = {
          enable = lib.mkEnableOption "Enable Strata, a server for Qwen3.8-Flash-Next and Qwen4-35B-A3B";
          autoStart = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = ''
              Start the model at boot. It holds most of the GPU's VRAM and 35-55 GB of RAM while it runs,
              so by default it is started by hand with `systemctl start strata`.
            '';
          };
          model = lib.mkOption {
            type = lib.types.enum ["Q2_0" "IQ2_XS" "IQ3_XXS" "IQ3_S" "IQ1_M" "GSQ-RCO-Q3_K" "GSQ-RCO-Q3_K_XL" "GSQ-RCO-Q4_K_S"];
            default = "IQ2_XS";
            description = ''
              The model and its size. The names with GSQ-RCO are Qwen4-35B-A3B, which a card with 24 GB contains whole.
              The others are Qwen3.8-Flash-Next; IQ1_M is ISTA-DASLab's Coder release (half the experts, ~32 GB RAM).
            '';
          };
          context = lib.mkOption {
            type = lib.types.enum [8192 32768 65536 131072 262144 524288 1048576];
            default =
              if qwen4
              then 1048576
              else 262144;
            defaultText = lib.literalMD "the longest context of the model";
            description = "Maximum context in tokens; above 262144 only Qwen4-35B-A3B";
          };
          kv = lib.mkOption {
            type = lib.types.enum ["int8" "q4_0" "k8v4"];
            default = "int8";
            description = "KV cache precision above 8K context";
          };
          vramReserveMiB = lib.mkOption {
            type = lib.types.nullOr lib.types.ints.positive;
            default = 3072;
            description = ''
              VRAM the expert cache leaves free. On a GPU that also drives the desktop the engine's default
              (700 MiB) starves the compositor and browsers flicker; null uses the engine's default.
            '';
          };
          gpu = lib.mkOption {
            type = lib.types.either lib.types.int (lib.types.listOf lib.types.int);
            default = 0;
            description = ''
              GPU to run on, as nvidia-smi numbers them, or several sharing the model in a layer split
              (the first is the main card, put the fastest first)
            '';
          };
          layerSplit = lib.mkOption {
            type = lib.types.str;
            default = "auto";
            description = ''
              With several GPUs: where each later GPU's layers start ("18", "16,32"), or "auto" for the
              placement whose expert caches hold the most of the profile
            '';
          };
          cudaArchitectures = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = ["120"];
            description = "CUDA architectures to compile the engine for (120 = RTX 50, 89 = RTX 40, 86 = RTX 30)";
          };
          host = lib.mkOption {
            type = lib.types.str;
            default = "127.0.0.1";
            description = "Address the server listens on";
          };
          port = lib.mkOption {
            type = lib.types.port;
            default = 8080;
            description = "Port of the web app and the OpenAI/Anthropic compatible API";
          };
          openFirewall = lib.mkEnableOption "Open the firewall for the Strata port";
          dataDir = lib.mkOption {
            type = lib.types.str;
            default = "/var/lib/ai/strata";
            description = "Where the model files (~70-85 GB), the pack and the MTP draft layer are kept";
          };
          user = lib.mkOption {
            type = lib.types.str;
            default = "strata";
            description = "User the services run as (created when left at the default)";
          };
          vision = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Let the model read images (0.9 GB download, ~1.4 GB of VRAM for the encoder)";
            };
          };
          launcher = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [];
            description = ''
              A program and its arguments that start the server, such as one that takes the lock of a GPU.
              It runs as root and receives the command of the server, which drops to `user`, as its last arguments.
            '';
            example = ["/run/current-system/sw/bin/baton" "run" "--lock" "gpu" "--"];
          };
          extraArgs = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [];
            description = "Extra engine arguments";
          };
        };
      };
    };
  };

  config = lib.mkIf (cfg.enable && cfg.strata.enable) {
    assertions = [
      {
        assertion = qwen4 || ctx <= 262144;
        message = "modules.ai.strata.context: Qwen3.8-Flash-Next is trained for 262144 tokens, more needs a GSQ-RCO model";
      }
    ];
    environment = {
      persistence = lib.mkIf config.modules.boot.enable {
        "${persistPath}" = {
          directories = [cfg.strata.dataDir];
        };
      };
    };

    users = lib.mkIf (serviceUser == "strata") {
      users = {
        strata = {
          isSystemUser = true;
          group = "strata";
          extraGroups = ["video" "render"] ++ lib.optional (config.users.groups ? gpu-compute) "gpu-compute";
          home = cfg.strata.dataDir;
          createHome = false;
        };
      };
      groups = {
        strata = {};
      };
    };

    systemd = {
      tmpfiles = {
        rules = [
          "d ${cfg.strata.dataDir} 0750 ${serviceUser} - -"
        ];
      };
      services = {
        strata-prepare = {
          description = "Strata: download and prepare the model";
          after = ["network-online.target"];
          wants = ["network-online.target"];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            User = serviceUser;
            ExecStart = lib.getExe prepare;
            TimeoutStartSec = "infinity";
            WorkingDirectory = cfg.strata.dataDir;
          };
        };
        strata = {
          description = "Strata: model server";
          requires = ["strata-prepare.service"];
          after = ["strata-prepare.service"];
          wantedBy = lib.mkIf cfg.strata.autoStart ["multi-user.target"];
          environment = {
            HOME = lib.mkIf launcherPresence serviceAccount.home;
            USER = lib.mkIf launcherPresence serviceUser;
            LOGNAME = lib.mkIf launcherPresence serviceUser;
          };
          serviceConfig = {
            User = lib.mkIf (!launcherPresence) serviceUser;
            WorkingDirectory = cfg.strata.dataDir;
            ExecStartPre =
              if launcherPresence
              then "${installConfig} -o ${serviceUser} -g ${serviceAccount.group}"
              else installConfig;
            ExecStart =
              if launcherPresence
              then "${lib.escapeShellArgs cfg.strata.launcher} ${accountCommand} ${serverCommand}"
              else serverCommand;
            Restart = "on-failure";
            RestartSec = 10;
            TimeoutStartSec = "10min";
            LimitMEMLOCK = "infinity";
          };
        };
      };
    };

    security = {
      polkit = {
        enable = true;
        extraConfig =
          ''
            polkit.addRule(function(action, subject) {
              const unit = action.lookup("unit");
              if (action.id == "org.freedesktop.systemd1.manage-units" &&
                  (unit == "strata.service" || unit == "strata-prepare.service") &&
                  subject.user == "${config.modules.users.user}") {
                return polkit.Result.YES;
              }
            });
          '';
      };
    };

    networking = {
      firewall = lib.mkIf cfg.strata.openFirewall {
        allowedTCPPorts = [cfg.strata.port];
      };
    };
  };
}
