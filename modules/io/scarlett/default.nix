{
  pkgs,
  lib,
  ...
}: {config, ...}: let
  cfg = config.modules.io;
  scarlettCfg = cfg.scarlett;
  phantomPower =
    if scarlettCfg.useCloudLifter
    then "on"
    else "off";
  deepfilternet = pkgs.deepfilternet.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./deepfilternet-fixed-latency.patch];
  });
in {
  options = {
    modules = {
      io = {
        scarlett = {
          enable = lib.mkEnableOption "Enable Focusrite Scarlett 2i2 + SM7B declarative setup" // {default = false;};
          useCloudLifter = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = ''
              Enable 48V phantom power for CloudLifter/Fethead inline preamps.
              The CloudLifter requires phantom power to operate its active circuit,
              but does not pass voltage through to the SM7B (safe for dynamic mics).
              Set to false if using the Scarlett directly without an inline preamp.
            '';
          };
          inputGain = lib.mkOption {
            type = lib.types.nullOr (lib.types.ints.between 0 69);
            default = null;
            description = ''
              Gain of input 1 in dB, set at boot. The SM7B chain expects its input at the
              level this gain gives, so it belongs to the declaration. null leaves the gain
              the device stored.
            '';
          };
          clipSafe = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = ''
              Clip Safe of input 1: the Scarlett lowers its own gain before the converter
              clips on a sudden peak (shout, laugh).
            '';
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.scarlett.enable) {
    services.udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="sound", ATTRS{idVendor}=="1235", TAG+="systemd", ENV{SYSTEMD_WANTS}+="scarlett-init.service"
      ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="1235", ATTR{idProduct}=="8219", ATTR{power/autosuspend}="-1", ATTR{power/control}="on"
    '';

    systemd.services.scarlett-init = {
      description = "Initialize Focusrite Scarlett 2i2 ALSA controls";
      after = ["systemd-udev-settle.service"];
      path = [pkgs.alsa-utils pkgs.gawk pkgs.coreutils];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = false;
        ExecStart = "${pkgs.writeShellScript "scarlett-init" ''
          if [ -f /run/scarlett-init.done ]; then
            echo "scarlett-init: already ran this boot cycle, skipping"
            exit 0
          fi

          sleep 2

          card=$(aplay -l 2>/dev/null | grep -i scarlett | head -1 | awk '{gsub(":", "", $2); print $2}')
          if [ -z "$card" ]; then
            echo "scarlett-init: Scarlett card not found, skipping"
            exit 0
          fi

          touch /run/scarlett-init.done

          echo "scarlett-init: using card $card"
          amixer -c "$card" cset name='Line In 1 Air Capture Enum' 'Off'
          amixer -c "$card" cset name='Line In 1-2 Phantom Power Capture Switch' ${phantomPower}
          ${lib.optionalString (scarlettCfg.inputGain != null) ''
            amixer -c "$card" cset name='Line In 1 Gain Capture Volume' ${toString scarlettCfg.inputGain}
          ''}
          amixer -c "$card" cset name='Line In 1 Safe Capture Switch' ${
            if scarlettCfg.clipSafe
            then "on"
            else "off"
          }
          amixer -c "$card" cset name='Direct Monitor Playback Enum' 'Off'
        ''}";
      };
    };

    systemd.user.services.filter-chain = {
      overrideStrategy = "asDropin";
      wantedBy = ["default.target"];
      environment.LADSPA_PATH = lib.mkForce (lib.makeSearchPath "lib/ladspa" [
        pkgs.lsp-plugins
        deepfilternet
      ]);
    };

    services.pipewire.wireplumber.extraConfig."50-sm7b-default" = {
      "wireplumber.settings" = {
        "default.audio.source" = "SM7B_Processed";
      };
    };

    services.pipewire.configPackages = [
      (pkgs.writeTextDir "share/pipewire/filter-chain.conf.d/51-sm7b-chain.conf" (builtins.toJSON {
        "context.modules" = [
          {
            name = "libpipewire-module-filter-chain";
            flags = ["nofail"];
            args = {
              "node.description" = "SM7B Processed";
              "media.name" = "SM7B Processed";
              "filter.graph" = {
                nodes = [
                  {
                    type = "builtin";
                    name = "hp1";
                    label = "bq_highpass";
                    control = {
                      "Freq" = 85.0;
                      "Q" = 0.5412;
                    };
                  }
                  {
                    type = "builtin";
                    name = "hp2";
                    label = "bq_highpass";
                    control = {
                      "Freq" = 85.0;
                      "Q" = 1.3066;
                    };
                  }
                  {
                    type = "builtin";
                    name = "headroom";
                    label = "linear";
                    control = {
                      "Mult" = 0.7079;
                      "Add" = 0.0;
                    };
                  }
                  {
                    type = "ladspa";
                    name = "denoise";
                    plugin = "${deepfilternet}/lib/ladspa/libdeep_filter_ladspa.so";
                    label = "deep_filter_mono";
                    control = {
                      "Attenuation Limit (dB)" = 30.0;
                      "Min Processing Buffer (frames)" = 3.0;
                    };
                  }
                  {
                    type = "ladspa";
                    name = "expander";
                    plugin = "${pkgs.lsp-plugins}/lib/ladspa/lsp-plugins-ladspa.so";
                    label = "http://lsp-plug.in/plugins/ladspa/expander_mono";
                    control = {
                      "Expander mode" = 0;
                      "Attack threshold (G)" = 0.0015849;
                      "Ratio" = 2.0;
                      "Attack time (ms)" = 2.0;
                      "Hold time (ms)" = 80.0;
                      "Release time (ms)" = 150.0;
                      "High-pass filter mode" = 2;
                      "High-pass filter frequency (Hz)" = 200.0;
                    };
                  }
                  {
                    type = "builtin";
                    name = "warmth";
                    label = "bq_lowshelf";
                    control = {
                      "Freq" = 200.0;
                      "Q" = 0.707;
                      "Gain" = -3.0;
                    };
                  }
                  {
                    type = "ladspa";
                    name = "compressor";
                    plugin = "${pkgs.lsp-plugins}/lib/ladspa/lsp-plugins-ladspa.so";
                    label = "http://lsp-plug.in/plugins/ladspa/compressor_mono";
                    control = {
                      "Attack threshold (G)" = 0.019953;
                      "Ratio" = 3.0;
                      "Attack time (ms)" = 10.0;
                      "Release time (ms)" = 120.0;
                      "Knee (G)" = 0.5012;
                      "Makeup gain (G)" = 11.220;
                    };
                  }
                  {
                    type = "builtin";
                    name = "presence";
                    label = "bq_peaking";
                    control = {
                      "Freq" = 3500.0;
                      "Q" = 0.8;
                      "Gain" = 2.0;
                    };
                  }
                  {
                    type = "builtin";
                    name = "air";
                    label = "bq_highshelf";
                    control = {
                      "Freq" = 9000.0;
                      "Q" = 0.707;
                      "Gain" = 2.0;
                    };
                  }
                  {
                    type = "ladspa";
                    name = "deesser";
                    plugin = "${pkgs.lsp-plugins}/lib/ladspa/lsp-plugins-ladspa.so";
                    label = "http://lsp-plug.in/plugins/ladspa/deesser_mono";
                    control = {
                      "High-pass filter frequency (Hz)" = 5000.0;
                      "Low-pass filter frequency (Hz)" = 12000.0;
                      "Low-pass filter slope" = 1;
                      "Peak filter 1 on" = 0;
                      "Threshold (G)" = 0.031623;
                      "Ratio" = 4.0;
                      "Attack time (ms)" = 1.0;
                      "Release time (ms)" = 40.0;
                    };
                  }
                  {
                    type = "ladspa";
                    name = "limiter";
                    plugin = "${pkgs.lsp-plugins}/lib/ladspa/lsp-plugins-ladspa.so";
                    label = "http://lsp-plug.in/plugins/ladspa/limiter_mono";
                    control = {
                      "Threshold (G)" = 0.84140;
                      "Gain boost" = 0;
                      "Lookahead (ms)" = 5.0;
                      "Automatic level regulation" = 0;
                    };
                  }
                ];
                links = [
                  {
                    output = "hp1:Out";
                    input = "hp2:In";
                  }
                  {
                    output = "hp2:Out";
                    input = "headroom:In";
                  }
                  {
                    output = "headroom:Out";
                    input = "denoise:Audio In";
                  }
                  {
                    output = "denoise:Audio Out";
                    input = "expander:Input";
                  }
                  {
                    output = "expander:Output";
                    input = "warmth:In";
                  }
                  {
                    output = "warmth:Out";
                    input = "compressor:Input";
                  }
                  {
                    output = "compressor:Output";
                    input = "presence:In";
                  }
                  {
                    output = "presence:Out";
                    input = "air:In";
                  }
                  {
                    output = "air:Out";
                    input = "deesser:Input";
                  }
                  {
                    output = "deesser:Output";
                    input = "limiter:Input";
                  }
                ];
                inputs = ["hp1:In"];
                outputs = ["limiter:Output"];
              };
              "capture.props" = {
                "node.name" = "capture.sm7b";
                "audio.position" = ["FL"];
                "stream.dont-remix" = true;
                "node.passive" = true;
                "node.dont-fallback" = true;
                "node.linger" = true;
                "target.object" = "alsa_input.usb-Focusrite_Scarlett_2i2_4th_Gen_S2AJV133401118-00.HiFi__Mic1__source";
                "state.restore-props" = "false";
              };
              "playback.props" = {
                "node.name" = "SM7B_Processed";
                "node.description" = "SM7B Processed (Shure SM7B + Scarlett 2i2 4th Gen)";
                "media.class" = "Audio/Source";
                "audio.channels" = 1;
                "audio.position" = ["FL"];
                "priority.session" = 2000;
                "state.restore-props" = "false";
              };
            };
          }
        ];
      }))
    ];
  };
}
