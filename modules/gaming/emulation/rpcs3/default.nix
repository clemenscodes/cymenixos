{
  pkgs,
  lib,
  ...
}:
{
  config,
  ...
}:
let
  cfg = config.modules.gaming.emulation;
  ps3bios = import ./firmware { inherit pkgs; };
  rpcs3Revision = "eee3f0f7c285f2b8aa18fec278a2146c5cd874eb";
  rpcs3 = pkgs.rpcs3.overrideAttrs (oldAttrs: {
    version = "0.0.43-unstable-2026-11-05";

    src = pkgs.fetchFromGitHub {
      owner = "RPCS3";
      repo = "rpcs3";
      rev = rpcs3Revision;
      hash = "sha256-U72B+HazIa811/QnZk+5mm+Gwx0DGTPeQvcUVf47pjs=";
      postCheckout = ''
        cd $out/3rdparty
        git submodule update --init \
          fusion/fusion asmjit/asmjit yaml-cpp/yaml-cpp SoundTouch/soundtouch stblib/stb \
          feralinteractive/feralinteractive wolfssl/wolfssl
      '';
    };

    preConfigure = ''
      cat > ./rpcs3/git-version.h <<EOF
      #define RPCS3_GIT_VERSION "nixpkgs-${builtins.substring 0 7 rpcs3Revision}"
      #define RPCS3_GIT_FULL_BRANCH "RPCS3/rpcs3/master"
      #define RPCS3_GIT_BRANCH "HEAD"
      #define RPCS3_GIT_VERSION_NO_UPDATE 1
      EOF
    '';

    patches =
      (builtins.filter (patch: baseNameOf (toString patch) != "ffmpeg-9-pix-fmts.patch") (
        oldAttrs.patches or [ ]
      ))
      ++ [
        ./unattended-install.patch
        ./app-id.patch
      ];

    passthru = builtins.removeAttrs (oldAttrs.passthru or { }) [ "updateScript" ];
  });
  user = config.modules.users.name;
  rpcs3-provision = pkgs.writeShellApplication {
    name = "rpcs3-provision";
    runtimeInputs = [
      rpcs3
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gawk
      pkgs.gnused
      pkgs.findutils
      pkgs.procps
      pkgs.util-linux
      pkgs.xvfb-run
    ];
    text = ''
      config_dir="$HOME/.config/rpcs3"
      log_file="$HOME/.cache/rpcs3/RPCS3.log"
      stamp_dir="$config_dir/.provisioned"
      pup="$config_dir/bios/PS3UPDAT.PUP"
      gui_settings="$config_dir/GuiConfigs/CurrentSettings.ini"

      mkdir -p "$stamp_dir" "$config_dir/GuiConfigs" "$HOME/.cache/rpcs3"

      if [ ! -f "$pup" ]; then
        echo "PS3UPDAT.PUP not found at $pup" >&2
        exit 1
      fi

      set_ini_key() {
        section="[$1]"
        key="$2"
        value="$3"
        touch "$gui_settings"
        awk -v section="$section" -v key="$key" -v value="$value" '
          /^\[/ {
            if (insec && !done) {
              print key "=" value
              done = 1
            }
            insec = ($0 == section)
            if (insec) {
              seensec = 1
            }
          }
          insec && index($0, key "=") == 1 {
            print key "=" value
            done = 1
            next
          }
          { print }
          END {
            if (!seensec) {
              print section
              print key "=" value
            } else if (!done) {
              print key "=" value
            }
          }
        ' "$gui_settings" > "$gui_settings.tmp" && mv "$gui_settings.tmp" "$gui_settings"
      }

      set_ini_key main_window infoBoxEnabledInstallPUP false
      set_ini_key main_window infoBoxEnabledInstallPKG false
      set_ini_key main_window infoBoxEnabledWelcome false
      set_ini_key Meta currentStylesheet "${cfg.rpcs3.theme}"

      if pgrep -x rpcs3 > /dev/null 2>&1; then
        echo "RPCS3 laeuft und ueberschreibt CurrentSettings.ini beim Beenden," >&2
        echo "die Oberflaechen Einstellungen greifen erst nach einem Neustart." >&2
      fi

      launch_rpcs3() {
        : > "$log_file"
        setsid xvfb-run -a env -u WAYLAND_DISPLAY QT_QPA_PLATFORM=xcb RPCS3_UNATTENDED=1 \
          rpcs3 "$@" >/dev/null 2>&1 &
        rpcs3_pid=$!
      }

      stop_rpcs3() {
        kill -TERM -"$rpcs3_pid" >/dev/null 2>&1 || true
        waited=0
        while kill -0 -"$rpcs3_pid" >/dev/null 2>&1 && [ "$waited" -lt 10 ]; do
          sleep 1
          waited=$((waited + 1))
        done
        kill -KILL -"$rpcs3_pid" >/dev/null 2>&1 || true
        wait "$rpcs3_pid" >/dev/null 2>&1 || true
      }

      log_count() {
        grep -cE "$1" "$log_file" 2>/dev/null || true
      }

      await_install() {
        want_firmware="$1"
        want_packages="$2"
        want_licenses="$3"
        deadline="$4"
        waited=0
        while [ "$waited" -lt "$deadline" ]; do
          sleep 1
          waited=$((waited + 1))
          if [ "$(log_count "Successfully installed PS3 firmware")" -ge "$want_firmware" ] &&
            [ "$(log_count "Successfully installed .* \(title_id=")" -ge "$want_packages" ] &&
            [ "$(log_count "Successfully copied")" -ge "$want_licenses" ]; then
            return 0
          fi
          if grep -qE "installation failed|Failed to install|Failure!|Partially installed|Cannot install|does not match the target app version" "$log_file" 2>/dev/null; then
            return 1
          fi
          if ! kill -0 "$rpcs3_pid" 2>/dev/null; then
            return 1
          fi
        done
        return 1
      }

      if [ ! -f "$config_dir/dev_flash/vsh/etc/version.txt" ]; then
        echo "Installing PS3 firmware"
        launch_rpcs3 --installfw "$pup"
        if await_install 1 0 0 300; then
          stop_rpcs3
          echo "Firmware installed"
        else
          stop_rpcs3
          echo "Firmware installation failed" >&2
          exit 1
        fi
      fi

      install_tree() {
        root="$1"
        [ -d "$root" ] || return 0
        while IFS= read -r dir; do
          stamp="$stamp_dir/$(echo "$dir" | tr -c "A-Za-z0-9" "_").done"
          if [ -f "$stamp" ]; then
            continue
          fi
          pkgs=$(find "$dir" -maxdepth 1 -iname "*.pkg" | wc -l)
          lics=$(find "$dir" -maxdepth 1 \( -iname "*.rap" -o -iname "*.edat" \) | wc -l)
          echo "Installing $(basename "$dir") ($pkgs packages, $lics licenses)"
          launch_rpcs3 --installpkg "$dir"
          if await_install 0 "$pkgs" "$lics" 900; then
            stop_rpcs3
            touch "$stamp"
          else
            stop_rpcs3
            echo "Failed to install packages from $dir" >&2
            return 1
          fi
        done < <(find "$root" \( -iname "*.pkg" -o -iname "*.rap" -o -iname "*.edat" \) -printf "%h\n" | sort -u)
      }

      install_eboot() {
        serial="$1"
        source="$2"
        [ -f "$source" ] || return 0
        install -D -m 644 "$source" \
          "$config_dir/dev_hdd0/game/$serial/USRDIR/EBOOT.BIN"
        echo "Installed replacement EBOOT for $serial"
      }

      ${lib.concatStrings (
        lib.mapAttrsToList (
          _: game:
          ''
            install_tree "${game.source}/Patches"
            install_tree "${game.source}/DLC"
          ''
          + lib.optionalString (game.eboot != null) ''
            install_eboot "${game.serial}" "${game.eboot}"
          ''
        ) games
      )}

      echo "RPCS3 provisioning complete"
    '';
  };
  games = lib.filterAttrs (_: game: game.enable) cfg.rpcs3.games;
  gameCustomConfigs = lib.mapAttrs' (
    _: game:
    lib.nameValuePair "rpcs3/custom_configs/config_${game.serial}.yml" (rpcs3File {
      text = game.customConfig;
    })
  ) (lib.filterAttrs (_: game: game.customConfig != null) games);
  gamePatchFiles = lib.mapAttrs' (
    _: game:
    lib.nameValuePair "rpcs3/patches/${game.serial}_patch.yml" (rpcs3File {
      source = game.patches;
    })
  ) (lib.filterAttrs (_: game: game.patches != null) games);
  rpcs3File =
    file:
    file
    // {
      force = true;
      mutable = true;
    };
  gameRegistry = lib.concatStrings (
    lib.mapAttrsToList (
      _: game: "${game.serial}: /home/${user}/Games/${game.link}/${game.disc}\n"
    ) games
  );
  gamePatchConfig = lib.concatStrings (
    lib.mapAttrsToList (
      _: game:
      "${game.patch.hash}:\n"
      + lib.concatMapStrings (
        name:
        "  ${name}:\n"
        + "    \"${game.patch.title}\":\n"
        + "      ${game.serial}:\n"
        + "        ${game.patch.version}:\n"
        + "          Enabled: true\n"
      ) game.patch.enabled
    ) (lib.filterAttrs (_: game: game.patch.enabled != [ ]) games)
  );
in
{
  options = {
    modules = {
      gaming = {
        emulation = {
          rpcs3 = {
            enable = lib.mkEnableOption "Enable rpcs3 emulation (PlayStation 3)" // {
              default = false;
            };
            theme = lib.mkOption {
              type = lib.types.str;
              default = "Darker Style by TheMitoSan";
              description = "Name of the GUI stylesheet from GuiConfigs, without the qss suffix";
            };
            games = lib.mkOption {
              default = { };
              description = ''
                Games to provision and configure. The attribute name is the
                identity of the game inside this module. It names the folder
                under ~/Games that the registry boots through, and a per title
                configuration and a patch are keyed by it.
              '';
              example = lib.literalExpression ''
                {
                  uncharted3 = {
                    source = "/mnt/raid/Games/U3";
                    displayName = "Uncharted 3: Drake's Deception™";
                    serial = "BCES01175";
                    customConfig = builtins.readFile ./uncharted3/config.yml;
                    patch = {
                      title = "Uncharted 3: Drake's Deception";
                      hash = "PPU-0000000000000000000000000000000000000000";
                      version = "01.20";
                      enabled = ["Skip Intro" "Unlock FPS"];
                    };
                  };
                }
              '';
              type = lib.types.attrsOf (
                lib.types.submodule (
                  {
                    config,
                    ...
                  }:
                  {
                    options = {
                      enable = lib.mkEnableOption "Enable this game" // {
                        default = true;
                      };
                      source = lib.mkOption {
                        type = lib.types.str;
                        description = ''
                          Directory containing the disc dump, its DLC and its
                          Patches. It does not have to exist yet, a game whose files
                          are still missing is simply skipped when provisioning.
                        '';
                      };
                      disc = lib.mkOption {
                        type = lib.types.str;
                        default = "Game";
                        description = "Subdirectory of source holding PS3_DISC.SFB";
                      };
                      link = lib.mkOption {
                        type = lib.types.str;
                        default = builtins.baseNameOf config.source;
                        defaultText = lib.literalExpression "builtins.baseNameOf source";
                        description = ''
                          Name of the symlink under ~/Games that points at source,
                          so the game is booted from a path that does not depend on
                          where the dump is kept.
                        '';
                      };
                      displayName = lib.mkOption {
                        type = lib.types.str;
                        description = ''
                          What the title is called. It is what a patch is named
                          after where the patch does not say so itself, see
                          patch.title.
                        '';
                      };
                      serial = lib.mkOption {
                        type = lib.types.str;
                        example = "BCES00757";
                        description = ''
                          Title id of the disc. RPCS3 names the per game
                          configuration after it, so it has to be the serial of the
                          dump in source and not that of another region.
                        '';
                      };
                      customConfig = lib.mkOption {
                        type = lib.types.nullOr lib.types.lines;
                        default = null;
                        example = lib.literalExpression "builtins.readFile ./uncharted2/config.yml";
                        description = ''
                          The per title configuration RPCS3 keeps under
                          custom_configs. Null runs the game on the emulator wide
                          config.yml.
                        '';
                      };
                      patches = lib.mkOption {
                        type = lib.types.nullOr lib.types.path;
                        default = null;
                        example = lib.literalExpression "./games/uncharted2/patch.yml";
                        description = ''
                          Patch definitions of this game that the community
                          database does not carry, installed under
                          patches/<serial>_patch.yml, which is the name RPCS3
                          loads for the title it is booting. A patch declared
                          here reaches this game and no other, so two games
                          declaring one cannot overwrite each other. Null means
                          patch.yml and imported_patch.yml are all this game
                          gets.
                        '';
                      };
                      eboot = lib.mkOption {
                        type = lib.types.nullOr lib.types.str;
                        default = null;
                        example = "/mnt/raid/Games/GTA5REV/rev/EBOOT.BIN";
                        description = ''
                          Path to an EBOOT.BIN that replaces the one the title
                          update leaves at dev_hdd0/game/<serial>/USRDIR, copied
                          there by the provisioning service after that update is
                          installed. It is a filesystem path read at activation
                          and not a store path, so a fifteen megabyte modified
                          executable neither enters the world readable store nor
                          has to exist when the configuration is evaluated, and a
                          game whose replacement has not arrived yet is skipped
                          like a missing dump. Null leaves the executable the
                          update installed in place.
                        '';
                      };
                      patch = {
                        title = lib.mkOption {
                          type = lib.types.str;
                          default = config.displayName;
                          defaultText = lib.literalExpression "displayName";
                          description = ''
                            The name of the game AS patch.yml spells it. It is a key
                            there, so a stray trademark sign or a missing subtitle
                            means every patch below is ignored.
                          '';
                        };
                        hash = lib.mkOption {
                          type = lib.types.str;
                          default = "";
                          example = "PPU-a3a5789c12711291dfe16a7d5d81c906d2b4c0c2";
                          description = ''
                            Hash of the game binary the patches belong to, as
                            patch.yml and the RPCS3 log spell it.
                          '';
                        };
                        version = lib.mkOption {
                          type = lib.types.str;
                          default = "";
                          example = "01.09";
                          description = "Disc revision the patches were written for";
                        };
                        enabled = lib.mkOption {
                          type = lib.types.listOf lib.types.str;
                          default = [ ];
                          example = [
                            "Skip Intro"
                            "Unlock FPS"
                          ];
                          description = ''
                            Patches from patch.yml to switch on, by name. Every
                            patch is off until it is named here.
                          '';
                        };
                      };
                    };
                  }
                )
              );
            };
            rpcn = {
              secret = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                example = "rpcn";
                description = ''
                  Name of the sops secret holding the complete rpcn.yml. Null
                  leaves RPCN configuration to RPCS3 itself.
                '';
              };
            };
          };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.rpcs3.enable) {
    assertions = [
      {
        assertion =
          let
            serials = lib.mapAttrsToList (_: game: game.serial) games;
          in
          lib.length serials == lib.length (lib.unique serials);
        message =
          "modules.gaming.emulation.rpcs3.games: two enabled games share a serial ("
          + lib.concatStringsSep ", " (lib.mapAttrsToList (_: game: game.serial) games)
          + "). A serial can have at most one enabled game.";
      }
    ];
    modules = {
      gaming = {
        emulation = {
          rpcs3 = {
            games = {
              uncharted2 = {
                source = lib.mkDefault "/mnt/raid/Games/U2";
                displayName = "Uncharted 2: Among Thieves™";
                serial = "BCES00757";
                customConfig = builtins.readFile ./games/uncharted2/config.yml;
                patches = ./games/uncharted2/patch.yml;
                patch = {
                  title = "Uncharted 2: Among Thieves";
                  hash = lib.mkDefault "PPU-a3a5789c12711291dfe16a7d5d81c906d2b4c0c2";
                  version = lib.mkDefault "01.09";
                  enabled = [
                    "Skip Intro"
                    "Unlock FPS"
                    "Fix deferred mesh stats crash"
                    "Disable Mesh Trimming"
                    "Enable GPU Lighting"
                    "Disable SPU Post-processing"
                    "Disable Depth of Field"
                    "Disable Velocity Motion Blur"
                    "Disable SSAO"
                    "Disable Motion Blur"
                  ];
                };
              };
              uncharted3 = {
                source = lib.mkDefault "/mnt/raid/Games/U3";
                displayName = "Uncharted 3: Drake's Deception™";
                serial = "BCES01670";
                customConfig = builtins.readFile ./games/uncharted3/config.yml;
                patch = {
                  title = "Uncharted 3: Drake's Deception";
                  hash = lib.mkDefault "PPU-02a88c3c6cd415b0bb81f1606bc743835881a4ba";
                  version = lib.mkDefault "01.19";
                  enabled = [
                    "Skip Intro"
                    "Unlock FPS"
                    "Disable Mesh Trimming"
                    "Enable GPU Lighting"
                    "Disable Depth of Field"
                    "Disable SSAO"
                    "Disable Motion Blur"
                    "Disable in-built MLAA"
                    "Performance (WCB)"
                  ];
                };
              };
              tlou = {
                source = lib.mkDefault "/mnt/raid/Games/TLOU";
                displayName = "The Last of Us™";
                serial = "BCES01584";
                customConfig = builtins.readFile ./games/tlou/config.yml;
                patch = {
                  title = "The Last of Us";
                  hash = lib.mkDefault "PPU-120fb71f7352d62521c639b0e99f960018c10a56";
                  version = lib.mkDefault "01.11";
                  enabled = [
                    "Skip Intro"
                    "Unlock FPS"
                    "Disable Mesh trimming"
                    "Enable GPU Lighting"
                    "Disable Depth of Field"
                    "Disable SSAO"
                    "Disable Motion Blur"
                    "Disable in-built MLAA"
                    "WCB/WDB Performance fix"
                  ];
                };
              };
              gta5 = {
                source = lib.mkDefault "/mnt/raid/Games/GTA5";
                displayName = "Grand Theft Auto V";
                serial = "BLES01807";
                customConfig = builtins.readFile ./games/gta5/config.yml;
                patches = ./games/gta5/patch.yml;
                patch = {
                  title = "Grand Theft Auto V (Grand Theft Auto 5)";
                  hash = lib.mkDefault "PPU-918a2bb3b48af4dcf3b8c940318ac1a7e833791f";
                  version = lib.mkDefault "01.06";
                  enabled = [
                    "60 FPS"
                    "Skip Rockstar Boot Logo"
                  ];
                };
              };
              gta5rev = {
                enable = lib.mkDefault false;
                source = lib.mkDefault "/mnt/raid/Games/GTA5REV";
                displayName = "Grand Theft Auto V";
                serial = "BLES01807";
                customConfig = builtins.readFile ./games/gta5/config.yml;
                eboot = lib.mkDefault null;
                patch = {
                  title = "Grand Theft Auto V (Grand Theft Auto 5)";
                };
              };
            };
          };
        };
      };
    };
    systemd = {
      tmpfiles = {
        rules = lib.mapAttrsToList (
          _: game: "L /home/${user}/Games/${game.link} - - - - ${game.source}"
        ) games;
      };
    };
    home-manager = lib.mkIf (config.modules.home-manager.enable) {
      users = {
        ${user} = {
          systemd = {
            user = {
              services = {
                rpcs3-provision = {
                  Unit = {
                    Description = "Provision RPCS3 firmware, game patches and DLC";
                  };
                  Service = {
                    Type = "oneshot";
                    ExecStart = "${rpcs3-provision}/bin/rpcs3-provision";
                  };
                  Install = {
                    WantedBy = [ "default.target" ];
                  };
                };
              };
            };
          };
          xdg = {
            configFile = gameCustomConfigs // gamePatchFiles;
          };
          sops = lib.mkIf (cfg.rpcs3.rpcn.secret != null) {
            secrets = {
              ${cfg.rpcs3.rpcn.secret} = {
                path = "/home/${user}/.config/rpcs3/rpcn.yml";
              };
            };
          };
          home = {
            packages = [
              pkgs.rusty-psn-gui
              rpcs3
              rpcs3-provision
            ];
            file = {
              ".config/rpcs3/bios" = {
                source = "${ps3bios}/bios";
              };
              ".config/rpcs3/config.yml" = rpcs3File {
                text = ''
                  Core:
                    PPU Decoder: Recompiler (LLVM)
                    PPU Threads: 2
                    PPU Debug: false
                    PPU Calling History: false
                    Save LLVM logs: false
                    Use LLVM CPU: ""
                    Max LLVM Compile Threads: 0
                    PPU LLVM Greedy Mode: false
                    LLVM Precompilation: true
                    Thread Scheduler Mode: Operating System
                    Set DAZ and FTZ: false
                    SPU Decoder: Recompiler (LLVM)
                    SPU Reservation Busy Waiting Percentage 1: 100
                    SPU Reservation Busy Waiting Enabled: false
                    SPU GETLLAR Busy Waiting Percentage: 100
                    Disable SPU GETLLAR Spin Optimization: false
                    SPU Debug: false
                    MFC Debug: false
                    Preferred SPU Threads: 0
                    SPU delay penalty: 3
                    SPU loop detection: false
                    Max SPURS Threads: 6
                    SPU Block Size: Safe
                    Accurate SPU DMA: false
                    Accurate SPU Reservations: true
                    Accurate Cache Line Stores: false
                    Accurate RSX reservation access: false
                    RSX FIFO Fetch Accuracy: Atomic
                    SPU Verification: true
                    SPU Cache: true
                    SPU Profiler: false
                    PPU Profiler: false
                    MFC Commands Shuffling Limit: 0
                    MFC Commands Timeout: 0
                    MFC Commands Shuffling In Steps: false
                    SPU XFloat Accuracy: Approximate
                    Accurate PPU 128-byte Reservation Op Max Length: 0
                    Stub PPU Traps: 0
                    Precise SPU Verification: false
                    PPU LLVM Java Mode Handling: true
                    PPU Vector NaN Handling: true
                    Use Accurate DFMA: true
                    PPU Set Saturation Bit: false
                    PPU Accurate Non-Java Mode: false
                    PPU Accurate Vector NaN Values: false
                    PPU Set FPCC Bits: false
                    Debug Console Mode: false
                    Hook static functions: false
                    Libraries Control:
                      []
                    HLE lwmutex: false
                    SPU LLVM Lower Bound: 0
                    SPU LLVM Upper Bound: 18446744073709551615
                    Clocks scale: 100
                    SPU Wake-Up Delay: 0
                    SPU Wake-Up Delay Thread Mask: 63
                    Max CPU Preempt Count: 0
                    Allow RSX CPU Preemptions: true
                    Sleep Timers Accuracy: As Host
                    Usleep Time Addend: 0
                    Performance Report Threshold: 500
                    Enable Performance Report: false
                    Assume External Debugger: false
                  VFS:
                    Enable /host_root/: false
                    Initialize Directories: true
                    Limit disk cache size: false
                    Disk cache maximum size (MB): 5120
                    Empty /dev_hdd0/tmp/: true
                  Video:
                    Renderer: Vulkan
                    Resolution: 1280x720
                    Aspect ratio: 16:9
                    Frame limit: Auto
                    Second Frame Limit: 0
                    MSAA: Auto
                    Shader Mode: Async Recompiler (multi-threaded)
                    Shader Precision: High
                    VSync Mode: Disabled
                    Write Color Buffers: false
                    Write Depth Buffer: false
                    Read Color Buffers: false
                    Read Depth Buffer: false
                    Handle RSX Memory Tiling: false
                    Log shader programs: false
                    Debug output: false
                    Debug overlay: false
                    Renderdoc Compatibility Mode: false
                    Use GPU texture scaling: false
                    Stretch To Display Area: false
                    Force High Precision Z buffer: false
                    Strict Rendering Mode: false
                    Disable ZCull Occlusion Queries: false
                    Disable Video Output: false
                    Disable Vertex Cache: false
                    Disable FIFO Reordering: false
                    Enable Frame Skip: false
                    Force CPU Blit: false
                    Disable On-Disk Shader Cache: false
                    Disable Vulkan Memory Allocator: false
                    Use full RGB output range: true
                    Strict Texture Flushing: false
                    Multithreaded RSX: false
                    Relaxed ZCULL Sync: false
                    Force Hardware MSAA Resolve: false
                    3D Display Enabled: false
                    3D Display Mode: Disabled
                    Screen size in inches: 24
                    Debug Program Analyser: false
                    Accurate ZCULL stats: true
                    Consecutive Frames To Draw: 1
                    Consecutive Frames To Skip: 1
                    Resolution Scale: 100
                    Anisotropic Filter Override: 0
                    Texture LOD Bias Addend: 0
                    Minimum Scalable Dimension: 16
                    Shader Compiler Threads: 0
                    Driver Recovery Timeout: 1000000
                    Driver Wake-Up Delay: 0
                    Vblank Rate: 60
                    Vblank NTSC Fixup: false
                    DECR memory layout: false
                    Allow Host GPU Labels: false
                    Disable MSL Fast Math: false
                    Disable Asynchronous Memory Manager: false
                    Output Scaling Mode: Bilinear
                    Record With Overlays: true
                    Disable Hardware ColorSpace Remapping: false
                    FidelityFX CAS Sharpening Intensity: 50
                    Vulkan:
                      Adapter: ""
                      Force primitive restart flag: false
                      Exclusive Fullscreen Mode: Automatic
                      Asynchronous Texture Streaming: false
                      Asynchronous Queue Scheduler: Safe
                      VRAM allocation limit (MB): 65536
                      Use Re-BAR for GPU uploads: true
                    Performance Overlay:
                      Enabled: false
                      Enable Framerate Graph: false
                      Enable Frametime Graph: false
                      Framerate datapoints: 50
                      Frametime datapoints: 170
                      Detail level: Medium
                      Framerate graph detail level: All
                      Frametime graph detail level: All
                      Metrics update interval (ms): 350
                      Font size (px): 10
                      Position: Top Left
                      Font: n023055ms.ttf
                      Horizontal Margin (%): 4
                      Vertical Margin (%): 7
                      Center Horizontally: false
                      Center Vertically: false
                      Opacity (%): 70
                      Body Color (hex): "#FFE138FF"
                      Body Background (hex): "#002339FF"
                      Title Color (hex): "#F26C24FF"
                      Title Background (hex): "#00000000"
                      Use Window Space: false
                    Shader Loading Dialog:
                      Allow custom background: true
                      Darkening effect strength: 30
                      Blur effect strength: 0
                  Audio:
                    Renderer: Cubeb
                    Audio Provider: CellAudio
                    RSXAudio Avport: HDMI 0
                    Dump to file: false
                    Convert to 16 bit: false
                    Audio Format: Stereo
                    Audio Formats: 0
                    Audio Channel Layout: Automatic
                    Audio Device: "@@@default@@@"
                    Master Volume: 100
                    Enable Buffering: true
                    Desired Audio Buffer Duration: 34
                    Enable Time Stretching: false
                    Disable Sampling Skip: false
                    Time Stretching Threshold: 75
                    Microphone Type: "Null"
                    Microphone Devices: "@@@@@@@@@@@@"
                    Music Handler: Qt
                  Input/Output:
                    Keyboard: "Null"
                    Mouse: Basic
                    Camera: "Null"
                    Camera type: Unknown
                    Camera flip: None
                    Camera ID: Default
                    SDL Camera ID: Default
                    Move: "Null"
                    Buzz emulated controller: "Null"
                    Turntable emulated controller: "Null"
                    GHLtar emulated controller: "Null"
                    Pad handler mode: Single-threaded
                    Keep pads connected: false
                    Pad handler sleep (microseconds): 1000
                    Background input enabled: true
                    Show move cursor: false
                    Paint move spheres: false
                    Allow move hue set by game: false
                    Lock overlay input to player one: false
                    Emulated Midi devices: Keyboardßßß@@@Keyboardßßß@@@Keyboardßßß@@@
                    Load SDL GameController Mappings: true
                    IO Debug overlay: false
                    Mouse Debug overlay: false
                    Fake Move Rotation Cone: 10
                    Fake Move Rotation Cone (Vertical): 10
                  System:
                    License Area: SCEA
                    Language: English (US)
                    Keyboard Type: English keyboard (US standard)
                    Enter button assignment: Enter with cross
                    Date Format: ddmmyyyy
                    Time Format: clock24
                    Console time offset (s): 0
                    System Name: RPCS3-582
                    Console PSID: 0x94F3031EAAABD51779A2BA59D6827F7B
                    HDD Model Name: ""
                    HDD Serial Number: ""
                    Process ARGV:
                      {}
                  Net:
                    Internet enabled: Disconnected
                    IP address: 0.0.0.0
                    Bind address: 0.0.0.0
                    DNS address: 8.8.8.8
                    IP swap list: ""
                    UPNP Enabled: false
                    PSN status: Disconnected
                    PSN Country: us
                    Clans Enabled: false
                  Savestate:
                    Start Paused: false
                    Suspend Emulation Savestate Mode: false
                    Compatible Savestate Mode: false
                    Inspection Mode Savestates: false
                    Save Disc Game Data: false
                    Maximum SaveState Files: 4
                    Maximum SaveState Files Space (MiB): 4096
                  Miscellaneous:
                    Automatically start games after boot: true
                    Exit RPCS3 when process finishes: false
                    Pause emulation on RPCS3 focus loss: false
                    Start games in fullscreen mode: true
                    Prevent display sleep while running games: true
                    Show trophy popups: true
                    Show RPCN popups: true
                    Show shader compilation hint: true
                    Show PPU compilation hint: true
                    Show autosave/autoload hint: false
                    Show pressure intensity toggle hint: true
                    Show analog limiter toggle hint: true
                    Show mouse and keyboard toggle hint: true
                    Show fatal error hints: false
                    Show capture hints: true
                    Use native user interface: true
                    Use recursive scan: false
                    GDB Server: 127.0.0.1:2345
                    Silence All Logs: false
                    Window Title Format: "FPS: %F | %R | %V | %T [%t]"
                    Pause Emulation During Home Menu: false
                    Play music during boot sequence: true
                    Enable GameMode: false
                  Log:
                    {}
                '';
              };
              ".config/rpcs3/games.yml" = rpcs3File {
                text = gameRegistry;
              };
              ".config/rpcs3/patches/patch.yml" = rpcs3File {
                source = ./patch.yml;
              };
              ".config/rpcs3/patch_config.yml" = rpcs3File {
                text = gamePatchConfig;
              };
              ".config/rpcs3/Icons/ui" = {
                source = "${rpcs3}/share/rpcs3/Icons/ui";
                recursive = true;
              };
              ".config/rpcs3/GuiConfigs" = {
                source = "${rpcs3}/share/rpcs3/GuiConfigs";
                recursive = true;
              };
              ".config/rpcs3/input_configs/gamecontrollerdb.txt" = rpcs3File {
                source = ./gamecontrollerdb.txt;
              };
              ".config/rpcs3/input_configs/active_input_configurations.yml" = rpcs3File {
                text = ''
                  Active Configurations:
                    global: Default
                '';
              };
              ".config/rpcs3/input_configs/global/Default.yml" = rpcs3File {
                text = ''
                  Player 1 Input:
                    Handler: SDL
                    Device: JoyMouse 1
                    Config:
                      Left Stick Left: LS X-
                      Left Stick Down: LS Y-
                      Left Stick Right: LS X+
                      Left Stick Up: LS Y+
                      Right Stick Left: RS X-
                      Right Stick Down: RS Y-
                      Right Stick Right: RS X+
                      Right Stick Up: RS Y+
                      Start: Start
                      Select: Back
                      PS Button: Guide
                      Square: West
                      Cross: South
                      Circle: East
                      Triangle: North
                      Left: Left
                      Down: Down
                      Right: Right
                      Up: Up
                      R1: RB
                      R2: RT
                      R3: RS
                      L1: LB
                      L2: LT
                      L3: LS
                      IR Nose: ""
                      IR Tail: ""
                      IR Left: ""
                      IR Right: ""
                      Tilt Left: ""
                      Tilt Right: ""
                      Motion Sensor X:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Y:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Z:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor G:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Orientation Reset Button: ""
                      Orientation Enabled: false
                      Pressure Intensity Button: ""
                      Pressure Intensity Percent: 50
                      Pressure Intensity Toggle Mode: false
                      Pressure Intensity Deadzone: 0
                      Analog Limiter Button: ""
                      Analog Limiter Toggle Mode: false
                      Left Stick Multiplier: 100
                      Right Stick Multiplier: 100
                      Left Stick Deadzone: 0
                      Right Stick Deadzone: 0
                      Left Stick Anti-Deadzone: 0
                      Right Stick Anti-Deadzone: 0
                      Left Trigger Threshold: 0
                      Right Trigger Threshold: 0
                      Left Pad Squircling Factor: 2400
                      Right Pad Squircling Factor: 2400
                      Color Value R: 0
                      Color Value G: 0
                      Color Value B: 20
                      Blink LED when battery is below 20%: true
                      Use LED as a battery indicator: false
                      LED battery indicator brightness: 10
                      Player LED enabled: true
                      Large Vibration Motor Multiplier: 100
                      Small Vibration Motor Multiplier: 100
                      Switch Vibration Motors: false
                      Mouse Movement Mode: Relative
                      Mouse Deadzone X Axis: 60
                      Mouse Deadzone Y Axis: 60
                      Mouse Acceleration X Axis: 200
                      Mouse Acceleration Y Axis: 250
                      Left Stick Lerp Factor: 100
                      Right Stick Lerp Factor: 100
                      Analog Button Lerp Factor: 100
                      Trigger Lerp Factor: 100
                      Device Class Type: 0
                      Vendor ID: 1356
                      Product ID: 616
                    Buddy Device: ""
                  Player 2 Input:
                    Handler: "Null"
                    Device: "Null"
                    Config:
                      Left Stick Left: ""
                      Left Stick Down: ""
                      Left Stick Right: ""
                      Left Stick Up: ""
                      Right Stick Left: ""
                      Right Stick Down: ""
                      Right Stick Right: ""
                      Right Stick Up: ""
                      Start: ""
                      Select: ""
                      PS Button: ""
                      Square: ""
                      Cross: ""
                      Circle: ""
                      Triangle: ""
                      Left: ""
                      Down: ""
                      Right: ""
                      Up: ""
                      R1: ""
                      R2: ""
                      R3: ""
                      L1: ""
                      L2: ""
                      L3: ""
                      IR Nose: ""
                      IR Tail: ""
                      IR Left: ""
                      IR Right: ""
                      Tilt Left: ""
                      Tilt Right: ""
                      Motion Sensor X:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Y:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Z:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor G:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Orientation Reset Button: ""
                      Orientation Enabled: false
                      Pressure Intensity Button: ""
                      Pressure Intensity Percent: 50
                      Pressure Intensity Toggle Mode: false
                      Pressure Intensity Deadzone: 0
                      Analog Limiter Button: ""
                      Analog Limiter Toggle Mode: false
                      Left Stick Multiplier: 100
                      Right Stick Multiplier: 100
                      Left Stick Deadzone: 0
                      Right Stick Deadzone: 0
                      Left Stick Anti-Deadzone: 0
                      Right Stick Anti-Deadzone: 0
                      Left Trigger Threshold: 0
                      Right Trigger Threshold: 0
                      Left Pad Squircling Factor: 8000
                      Right Pad Squircling Factor: 8000
                      Color Value R: 0
                      Color Value G: 0
                      Color Value B: 0
                      Blink LED when battery is below 20%: true
                      Use LED as a battery indicator: false
                      LED battery indicator brightness: 50
                      Player LED enabled: true
                      Large Vibration Motor Multiplier: 100
                      Small Vibration Motor Multiplier: 100
                      Switch Vibration Motors: false
                      Mouse Movement Mode: Relative
                      Mouse Deadzone X Axis: 60
                      Mouse Deadzone Y Axis: 60
                      Mouse Acceleration X Axis: 200
                      Mouse Acceleration Y Axis: 250
                      Left Stick Lerp Factor: 100
                      Right Stick Lerp Factor: 100
                      Analog Button Lerp Factor: 100
                      Trigger Lerp Factor: 100
                      Device Class Type: 0
                      Vendor ID: 0
                      Product ID: 0
                    Buddy Device: "Null"
                  Player 3 Input:
                    Handler: "Null"
                    Device: "Null"
                    Config:
                      Left Stick Left: ""
                      Left Stick Down: ""
                      Left Stick Right: ""
                      Left Stick Up: ""
                      Right Stick Left: ""
                      Right Stick Down: ""
                      Right Stick Right: ""
                      Right Stick Up: ""
                      Start: ""
                      Select: ""
                      PS Button: ""
                      Square: ""
                      Cross: ""
                      Circle: ""
                      Triangle: ""
                      Left: ""
                      Down: ""
                      Right: ""
                      Up: ""
                      R1: ""
                      R2: ""
                      R3: ""
                      L1: ""
                      L2: ""
                      L3: ""
                      IR Nose: ""
                      IR Tail: ""
                      IR Left: ""
                      IR Right: ""
                      Tilt Left: ""
                      Tilt Right: ""
                      Motion Sensor X:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Y:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Z:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor G:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Orientation Reset Button: ""
                      Orientation Enabled: false
                      Pressure Intensity Button: ""
                      Pressure Intensity Percent: 50
                      Pressure Intensity Toggle Mode: false
                      Pressure Intensity Deadzone: 0
                      Analog Limiter Button: ""
                      Analog Limiter Toggle Mode: false
                      Left Stick Multiplier: 100
                      Right Stick Multiplier: 100
                      Left Stick Deadzone: 0
                      Right Stick Deadzone: 0
                      Left Stick Anti-Deadzone: 0
                      Right Stick Anti-Deadzone: 0
                      Left Trigger Threshold: 0
                      Right Trigger Threshold: 0
                      Left Pad Squircling Factor: 8000
                      Right Pad Squircling Factor: 8000
                      Color Value R: 0
                      Color Value G: 0
                      Color Value B: 0
                      Blink LED when battery is below 20%: true
                      Use LED as a battery indicator: false
                      LED battery indicator brightness: 50
                      Player LED enabled: true
                      Large Vibration Motor Multiplier: 100
                      Small Vibration Motor Multiplier: 100
                      Switch Vibration Motors: false
                      Mouse Movement Mode: Relative
                      Mouse Deadzone X Axis: 60
                      Mouse Deadzone Y Axis: 60
                      Mouse Acceleration X Axis: 200
                      Mouse Acceleration Y Axis: 250
                      Left Stick Lerp Factor: 100
                      Right Stick Lerp Factor: 100
                      Analog Button Lerp Factor: 100
                      Trigger Lerp Factor: 100
                      Device Class Type: 0
                      Vendor ID: 0
                      Product ID: 0
                    Buddy Device: "Null"
                  Player 4 Input:
                    Handler: "Null"
                    Device: "Null"
                    Config:
                      Left Stick Left: ""
                      Left Stick Down: ""
                      Left Stick Right: ""
                      Left Stick Up: ""
                      Right Stick Left: ""
                      Right Stick Down: ""
                      Right Stick Right: ""
                      Right Stick Up: ""
                      Start: ""
                      Select: ""
                      PS Button: ""
                      Square: ""
                      Cross: ""
                      Circle: ""
                      Triangle: ""
                      Left: ""
                      Down: ""
                      Right: ""
                      Up: ""
                      R1: ""
                      R2: ""
                      R3: ""
                      L1: ""
                      L2: ""
                      L3: ""
                      IR Nose: ""
                      IR Tail: ""
                      IR Left: ""
                      IR Right: ""
                      Tilt Left: ""
                      Tilt Right: ""
                      Motion Sensor X:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Y:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Z:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor G:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Orientation Reset Button: ""
                      Orientation Enabled: false
                      Pressure Intensity Button: ""
                      Pressure Intensity Percent: 50
                      Pressure Intensity Toggle Mode: false
                      Pressure Intensity Deadzone: 0
                      Analog Limiter Button: ""
                      Analog Limiter Toggle Mode: false
                      Left Stick Multiplier: 100
                      Right Stick Multiplier: 100
                      Left Stick Deadzone: 0
                      Right Stick Deadzone: 0
                      Left Stick Anti-Deadzone: 0
                      Right Stick Anti-Deadzone: 0
                      Left Trigger Threshold: 0
                      Right Trigger Threshold: 0
                      Left Pad Squircling Factor: 8000
                      Right Pad Squircling Factor: 8000
                      Color Value R: 0
                      Color Value G: 0
                      Color Value B: 0
                      Blink LED when battery is below 20%: true
                      Use LED as a battery indicator: false
                      LED battery indicator brightness: 50
                      Player LED enabled: true
                      Large Vibration Motor Multiplier: 100
                      Small Vibration Motor Multiplier: 100
                      Switch Vibration Motors: false
                      Mouse Movement Mode: Relative
                      Mouse Deadzone X Axis: 60
                      Mouse Deadzone Y Axis: 60
                      Mouse Acceleration X Axis: 200
                      Mouse Acceleration Y Axis: 250
                      Left Stick Lerp Factor: 100
                      Right Stick Lerp Factor: 100
                      Analog Button Lerp Factor: 100
                      Trigger Lerp Factor: 100
                      Device Class Type: 0
                      Vendor ID: 0
                      Product ID: 0
                    Buddy Device: "Null"
                  Player 5 Input:
                    Handler: "Null"
                    Device: "Null"
                    Config:
                      Left Stick Left: ""
                      Left Stick Down: ""
                      Left Stick Right: ""
                      Left Stick Up: ""
                      Right Stick Left: ""
                      Right Stick Down: ""
                      Right Stick Right: ""
                      Right Stick Up: ""
                      Start: ""
                      Select: ""
                      PS Button: ""
                      Square: ""
                      Cross: ""
                      Circle: ""
                      Triangle: ""
                      Left: ""
                      Down: ""
                      Right: ""
                      Up: ""
                      R1: ""
                      R2: ""
                      R3: ""
                      L1: ""
                      L2: ""
                      L3: ""
                      IR Nose: ""
                      IR Tail: ""
                      IR Left: ""
                      IR Right: ""
                      Tilt Left: ""
                      Tilt Right: ""
                      Motion Sensor X:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Y:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Z:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor G:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Orientation Reset Button: ""
                      Orientation Enabled: false
                      Pressure Intensity Button: ""
                      Pressure Intensity Percent: 50
                      Pressure Intensity Toggle Mode: false
                      Pressure Intensity Deadzone: 0
                      Analog Limiter Button: ""
                      Analog Limiter Toggle Mode: false
                      Left Stick Multiplier: 100
                      Right Stick Multiplier: 100
                      Left Stick Deadzone: 0
                      Right Stick Deadzone: 0
                      Left Stick Anti-Deadzone: 0
                      Right Stick Anti-Deadzone: 0
                      Left Trigger Threshold: 0
                      Right Trigger Threshold: 0
                      Left Pad Squircling Factor: 8000
                      Right Pad Squircling Factor: 8000
                      Color Value R: 0
                      Color Value G: 0
                      Color Value B: 0
                      Blink LED when battery is below 20%: true
                      Use LED as a battery indicator: false
                      LED battery indicator brightness: 50
                      Player LED enabled: true
                      Large Vibration Motor Multiplier: 100
                      Small Vibration Motor Multiplier: 100
                      Switch Vibration Motors: false
                      Mouse Movement Mode: Relative
                      Mouse Deadzone X Axis: 60
                      Mouse Deadzone Y Axis: 60
                      Mouse Acceleration X Axis: 200
                      Mouse Acceleration Y Axis: 250
                      Left Stick Lerp Factor: 100
                      Right Stick Lerp Factor: 100
                      Analog Button Lerp Factor: 100
                      Trigger Lerp Factor: 100
                      Device Class Type: 0
                      Vendor ID: 0
                      Product ID: 0
                    Buddy Device: "Null"
                  Player 6 Input:
                    Handler: "Null"
                    Device: "Null"
                    Config:
                      Left Stick Left: ""
                      Left Stick Down: ""
                      Left Stick Right: ""
                      Left Stick Up: ""
                      Right Stick Left: ""
                      Right Stick Down: ""
                      Right Stick Right: ""
                      Right Stick Up: ""
                      Start: ""
                      Select: ""
                      PS Button: ""
                      Square: ""
                      Cross: ""
                      Circle: ""
                      Triangle: ""
                      Left: ""
                      Down: ""
                      Right: ""
                      Up: ""
                      R1: ""
                      R2: ""
                      R3: ""
                      L1: ""
                      L2: ""
                      L3: ""
                      IR Nose: ""
                      IR Tail: ""
                      IR Left: ""
                      IR Right: ""
                      Tilt Left: ""
                      Tilt Right: ""
                      Motion Sensor X:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Y:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Z:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor G:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Orientation Reset Button: ""
                      Orientation Enabled: false
                      Pressure Intensity Button: ""
                      Pressure Intensity Percent: 50
                      Pressure Intensity Toggle Mode: false
                      Pressure Intensity Deadzone: 0
                      Analog Limiter Button: ""
                      Analog Limiter Toggle Mode: false
                      Left Stick Multiplier: 100
                      Right Stick Multiplier: 100
                      Left Stick Deadzone: 0
                      Right Stick Deadzone: 0
                      Left Stick Anti-Deadzone: 0
                      Right Stick Anti-Deadzone: 0
                      Left Trigger Threshold: 0
                      Right Trigger Threshold: 0
                      Left Pad Squircling Factor: 8000
                      Right Pad Squircling Factor: 8000
                      Color Value R: 0
                      Color Value G: 0
                      Color Value B: 0
                      Blink LED when battery is below 20%: true
                      Use LED as a battery indicator: false
                      LED battery indicator brightness: 50
                      Player LED enabled: true
                      Large Vibration Motor Multiplier: 100
                      Small Vibration Motor Multiplier: 100
                      Switch Vibration Motors: false
                      Mouse Movement Mode: Relative
                      Mouse Deadzone X Axis: 60
                      Mouse Deadzone Y Axis: 60
                      Mouse Acceleration X Axis: 200
                      Mouse Acceleration Y Axis: 250
                      Left Stick Lerp Factor: 100
                      Right Stick Lerp Factor: 100
                      Analog Button Lerp Factor: 100
                      Trigger Lerp Factor: 100
                      Device Class Type: 0
                      Vendor ID: 0
                      Product ID: 0
                    Buddy Device: "Null"
                  Player 7 Input:
                    Handler: "Null"
                    Device: "Null"
                    Config:
                      Left Stick Left: ""
                      Left Stick Down: ""
                      Left Stick Right: ""
                      Left Stick Up: ""
                      Right Stick Left: ""
                      Right Stick Down: ""
                      Right Stick Right: ""
                      Right Stick Up: ""
                      Start: ""
                      Select: ""
                      PS Button: ""
                      Square: ""
                      Cross: ""
                      Circle: ""
                      Triangle: ""
                      Left: ""
                      Down: ""
                      Right: ""
                      Up: ""
                      R1: ""
                      R2: ""
                      R3: ""
                      L1: ""
                      L2: ""
                      L3: ""
                      IR Nose: ""
                      IR Tail: ""
                      IR Left: ""
                      IR Right: ""
                      Tilt Left: ""
                      Tilt Right: ""
                      Motion Sensor X:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Y:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor Z:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Motion Sensor G:
                        Axis: ""
                        Mirrored: false
                        Shift: 0
                      Orientation Reset Button: ""
                      Orientation Enabled: false
                      Pressure Intensity Button: ""
                      Pressure Intensity Percent: 50
                      Pressure Intensity Toggle Mode: false
                      Pressure Intensity Deadzone: 0
                      Analog Limiter Button: ""
                      Analog Limiter Toggle Mode: false
                      Left Stick Multiplier: 100
                      Right Stick Multiplier: 100
                      Left Stick Deadzone: 0
                      Right Stick Deadzone: 0
                      Left Stick Anti-Deadzone: 0
                      Right Stick Anti-Deadzone: 0
                      Left Trigger Threshold: 0
                      Right Trigger Threshold: 0
                      Left Pad Squircling Factor: 8000
                      Right Pad Squircling Factor: 8000
                      Color Value R: 0
                      Color Value G: 0
                      Color Value B: 0
                      Blink LED when battery is below 20%: true
                      Use LED as a battery indicator: false
                      LED battery indicator brightness: 50
                      Player LED enabled: true
                      Large Vibration Motor Multiplier: 100
                      Small Vibration Motor Multiplier: 100
                      Switch Vibration Motors: false
                      Mouse Movement Mode: Relative
                      Mouse Deadzone X Axis: 60
                      Mouse Deadzone Y Axis: 60
                      Mouse Acceleration X Axis: 200
                      Mouse Acceleration Y Axis: 250
                      Left Stick Lerp Factor: 100
                      Right Stick Lerp Factor: 100
                      Analog Button Lerp Factor: 100
                      Trigger Lerp Factor: 100
                      Device Class Type: 0
                      Vendor ID: 0
                      Product ID: 0
                    Buddy Device: "Null"
                '';
              };
            };
            persistence = lib.mkIf config.modules.boot.enable {
              "${config.modules.boot.impermanence.persistPath}" = {
                directories = [
                  ".config/rpcs3"
                  ".cache/rpcs3/cache"
                ];
              };
            };
          };
        };
      };
    };
  };
}
