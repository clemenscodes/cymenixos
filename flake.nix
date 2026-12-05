{
  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://cache.nixos-cuda.org"
      "https://hyprland.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    ];
  };
  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };
    wootswitch = {
      url = "github:clemenscodes/wootswitch";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    hyprhook = {
      url = "github:clemenscodes/hyprhook";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    impermanence = {
      url = "github:nix-community/impermanence";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nixvirt = {
      url = "github:clemenscodes/NixVirt";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    catppuccin = {
      url = "github:catppuccin/nix/86996e2c4ee6a091fddb10de56dd21a1a5972bcb";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
        home-manager = {
          follows = "home-manager";
        };
      };
    };
    anyrun = {
      url = "github:anyrun-org/anyrun";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    cymenixvim = {
      url = "github:clemenscodes/cymenixvim";
    };
    xremap-flake = {
      url = "github:xremap/nix-flake/8001f37b1ffe86e76b62f36afadee2f4acf90e70";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    pwndbg = {
      url = "github:pwndbg/pwndbg";
    };
    umu = {
      url = "github:Open-Wine-Components/umu-launcher?dir=packaging/nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    lutris-overlay = {
      url = "github:clemenscodes/lutris-overlay";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    yubikey-guide = {
      url = "github:drduh/YubiKey-Guide";
      flake = false;
    };
    obs-vkcapture = {
      url = "github:clemenscodes/obs-vkcapture";
      flake = false;
    };
    w3c = {
      url = "github:clemenscodes/W3ChampionsOnLinux";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    peon-ping = {
      url = "github:clemenscodes/peon-ping";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    evglow = {
      url = "github:clemenscodes/evglow";
    };
    claude = {
      url = "github:sadjow/claude-code-nix";
    };
    codex = {
      url = "github:sadjow/codex-cli-nix";
    };
    zed = {
      url = "github:zed-industries/zed/v0.225.13";
    };
    voxtype = {
      url = "github:peteonrails/voxtype";
    };
    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    hyprland.url = "github:hyprwm/Hyprland";
    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins";
      inputs.hyprland.follows = "hyprland";
    };
  };
  outputs =
    {
      self,
      nixpkgs,
      ...
    }@inputs:
    let
      inherit (pkgs) lib;
      system = "x86_64-linux";
      overlays = import ./overlays {
        inherit
          inputs
          pkgs
          lib
          system
          ;
      };
      pkgs = import nixpkgs {
        inherit system;
        overlays = overlays ++ [
          inputs.nix-cachyos-kernel.overlays.default
          inputs.nix-vscode-extensions.overlays.default
        ];
        config = {
          allowUnfreePredicate =
            pkg:
            builtins.elem (lib.getName pkg) [
              "nvidia-x11"
              "nvidia-settings"
              "nvidia-persistenced"
              "vscode"
              "vscode-extension-fill-labs-dependi"
              "vscode-extension-ms-vscode-remote-remote-wsl"
              "vscode-extension-ms-vscode-remote-remote-ssh-edit"
              "vscode-extension-ms-vscode-remote-remote-ssh"
              "vscode-extension-ms-vscode-remote-explorer"
              "vscode-extension-anthropic-claude-code"
              "claude-code"
              "untrap-for-youtube"
              "7zz"
              "binaryninja-free"
              "burpsuite"
              "calibre"
              "charles"
              "claude-desktop"
              "davinci-resolve"
              "davinci-resolve-studio"
              "discord"
              "discord-unwrapped"
              "hplip"
              "ida-free"
              "mongodb-compass"
              "postman"
              "spotify"
              "steam"
              "steam-original"
              "unrar"
              "wootility"
            ];
          permittedInsecurePackages = [
            "nodejs-20.20.2"
            "nodejs-slim-20.20.2"
            # bitwarden-desktop still depends on electron_39 (EOL). Drop once
            # nixpkgs bumps bitwarden-desktop to a supported electron.
            "electron-39.8.10"
          ];
        };
      };
    in
    {
      formatter = {
        ${system} = pkgs.callPackage ./nix/flake/formatter { };
      };

      packages = {
        ${system} = {
          inherit (pkgs) tongo vscode-powerpc-syntax;
        }
        // import ./nix/flake/packages {
          inherit (pkgs) callPackage lib;
        };
      };

      devShells = {
        ${system} = {
          default = pkgs.mkShell {
            nativeBuildInputs = with pkgs; [
              cymenixos-scripts
              nil
              alejandra
              self.formatter.${system}
            ];
          };
          machine = pkgs.mkShell {
            nativeBuildInputs = [
              pkgs.nil
              self.formatter.${system}
            ];
          };
        };
      };

      core = import ./src/core;

      legacyPackages = {
        ${system} = pkgs;
      };

      platforms = {
        ${system} = {
          linux = import ./src/adapter/platform/linux {
            core = import ./src/core;
            packages = pkgs // {
              cymenixvim = inputs.cymenixvim.packages.${system}.default // {
                source = inputs.cymenixvim.outPath;
              };
            };
          };
        };
      };

      lib = {
        ${system} = self.platforms.${system}.linux;
      };

      machine_run = {
        ${system} = pkgs.callPackage ./nix/flake/machine_run {
          core = import ./src/core;
        };
      };

      checks = {
        ${system} = import ./nix/flake/checks {
          inherit (pkgs) callPackage lib;
          packages = pkgs;
        };
      };

      nixosModules = {
        ${system} = {
          default = import ./modules {
            inherit inputs pkgs lib;
            cymenixos = self;
          };
        };
      };
    };
}
