{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:

with lib;

let
  systemBuilder = ''
    mkdir $out

    ${
      if config.boot.initrd.enable && config.boot.initrd.systemd.enable then
        ''
          cp "$systemd/lib/systemd/systemd" $out/init

          ${lib.optionalString (!config.system.nixos-init.enable) ''
            cp ${config.system.build.bootStage2} $out/prepare-root
            substituteInPlace $out/prepare-root --subst-var-by systemConfig $out
          ''}
        ''
      else
        ''
          cp ${config.system.build.bootStage2} $out/init
          substituteInPlace $out/init --subst-var-by systemConfig $out
        ''
    }

    ln -s ${config.system.build.etc}/etc $out/etc

    ln -s ${config.system.path} $out/sw
    ln -s "$systemd" $out/systemd

    echo -n "systemd ${toString config.systemd.package.interfaceVersion}" > $out/init-interface-version
    echo -n "$nixosLabel" > $out/nixos-version
    echo -n "${config.boot.kernelPackages.stdenv.hostPlatform.system}" > $out/system

    ${config.system.systemBuilderCommands}

    printf "%s " "''${extraDependencies[@]}" > "$out/extra-dependencies"

    ${optionalString (!config.boot.isContainer) ''
      ${config.boot.bootspec.writer}
      ${optionalString config.boot.bootspec.enableValidation ''${config.boot.bootspec.validator} "$out/${config.boot.bootspec.filename}"''}
    ''}
  '';

  baseSystem = pkgs.stdenvNoCC.mkDerivation (
    {
      name = "nixos-system-${config.system.name}-${config.system.nixos.label}";
      preferLocalBuild = true;
      allowSubstitutes = false;
      buildCommand = systemBuilder;

      systemd = config.systemd.package;

      nixosLabel = config.system.nixos.label;

      inherit (config.system) extraDependencies;
    }
    // config.system.systemBuilderArgs
    // {
      __structuredAttrs = true;
    }
  );

  baseSystemAssertWarn = lib.asserts.checkAssertWarn config.assertions config.warnings baseSystem;

  system =
    let
      inherit (config.system.replaceDependencies) replacements cutoffPackages;
    in
    if replacements == [ ] then
      baseSystemAssertWarn
    else
      (pkgs.replaceDependencies.override {
        replaceDirectDependencies = pkgs.replaceDirectDependencies.override {
          nix = config.nix.package;
        };
      })
        {
          drv = baseSystemAssertWarn;
          inherit replacements cutoffPackages;
        };

  systemWithBuildDeps = system.overrideAttrs (o: {
    systemBuildClosure = pkgs.closureInfo { rootPaths = [ system.drvPath ]; };
    buildCommand = o.buildCommand + ''
      ln -sn $systemBuildClosure $out/build-closure
    '';
  });

in

{
  imports = [
    (modulesPath + "/system/build.nix")
    (mkRemovedOptionModule [
      "nesting"
      "clone"
    ] "Use `specialisation.«name» = { inheritParentConfig = true; configuration = { ... }; }` instead.")
    (mkRemovedOptionModule [
      "nesting"
      "children"
    ] "Use `specialisation.«name».configuration = { ... }` instead.")
    (mkRenamedOptionModule
      [ "system" "forbiddenDependenciesRegex" ]
      [ "system" "forbiddenDependenciesRegexes" ]
    )
    (mkRenamedOptionModule
      [ "system" "replaceRuntimeDependencies" ]
      [ "system" "replaceDependencies" "replacements" ]
    )
    (mkRenamedOptionModule [ "system" "extraSystemBuilderCmds" ] [ "system" "systemBuilderCommands" ])
  ];

  options = {

    system.boot.loader.id = mkOption {
      internal = true;
      default = "";
      description = ''
        Id string of the used bootloader.
      '';
    };

    system.boot.loader.kernelFile = mkOption {
      internal = true;
      default = config.boot.kernelPackages.kernel.target;
      defaultText = literalExpression "config.boot.kernelPackages.kernel.target";
      type = types.str;
      description = ''
        Name of the kernel file to be passed to the bootloader.
      '';
    };

    system.boot.loader.initrdFile = mkOption {
      internal = true;
      default = "initrd";
      type = types.str;
      description = ''
        Name of the initrd file to be passed to the bootloader.
      '';
    };

    system.build = {
      toplevel = mkOption {
        type = types.package;
        readOnly = true;
        description = ''
          This option contains the store path that typically represents a NixOS system.

          You can read this path in a custom deployment tool for example.
        '';
      };
    };

    system.copySystemConfiguration = mkOption {
      type = types.bool;
      default = false;
      description = ''
        If enabled, copies the NixOS configuration file
        (usually {file}`/etc/nixos/configuration.nix`)
        and symlinks it from the resulting system
        (getting to {file}`/run/current-system/configuration.nix`).
        Note that only this single file is copied, even if it imports others.
        Warning: This feature cannot be used when the system is configured by a flake
      '';
    };

    system.systemBuilderCommands = mkOption {
      type = types.lines;
      internal = true;
      default = "";
      description = ''
        This code will be added to the builder creating the system store path.
      '';
    };

    system.systemBuilderArgs = mkOption {
      type = types.attrsOf types.unspecified;
      internal = true;
      default = { };
      description = ''
        `lib.mkDerivation` attributes that will be passed to the top level system builder.
      '';
    };

    system.forbiddenDependenciesRegexes = mkOption {
      default = [ ];
      example = [ "-dev$" ];
      type = types.listOf types.str;
      description = ''
        POSIX Extended Regular Expressions that match store paths that
        should not appear in the system closure, with the exception of {option}`system.extraDependencies`, which is not checked.
      '';
    };

    system.extraDependencies = mkOption {
      type = types.listOf types.pathInStore;
      default = [ ];
      description = ''
        A list of paths that should be included in the system
        closure but generally not visible to users.

        This option has also been used for build-time checks, but the
        `system.checks` option is more appropriate for that purpose as checks
        should not leave a trace in the built system configuration.
      '';
    };

    system.checks = mkOption {
      type = types.listOf types.package;
      default = [ ];
      description = ''
        Packages that are added as dependencies of the system's build, usually
        for the purpose of validating some part of the configuration.

        Unlike `system.extraDependencies`, these store paths do not
        become part of the built system configuration.
      '';
    };

    system.replaceDependencies = {
      replacements = mkOption {
        default = [ ];
        example = lib.literalExpression "[ ({ oldDependency = pkgs.openssl; newDependency = pkgs.callPackage /path/to/openssl { }; }) ]";
        type = types.listOf (
          types.submodule (
            { ... }:
            {
              imports = [
                (mkRenamedOptionModule [ "original" ] [ "oldDependency" ])
                (mkRenamedOptionModule [ "replacement" ] [ "newDependency" ])
              ];

              options.oldDependency = mkOption {
                type = types.package;
                description = "The original package to override.";
              };

              options.newDependency = mkOption {
                type = types.package;
                description = "The replacement package.";
              };
            }
          )
        );
        apply = map (
          { oldDependency, newDependency, ... }:
          {
            inherit oldDependency newDependency;
          }
        );
        description = ''
          List of packages to override without doing a full rebuild.
          The original derivation and replacement derivation must have the same
          name length, and ideally should have close-to-identical directory layout.
        '';
      };

      cutoffPackages = mkOption {
        default = lib.optionals config.boot.initrd.enable [ config.system.build.initialRamdisk ];
        defaultText = literalExpression "lib.optionals config.boot.initrd.enable [ config.system.build.initialRamdisk ]";
        type = types.listOf types.package;
        description = ''
          Packages to which no replacements should be applied.
          The initrd is matched by default, because its structure renders the replacement process ineffective and prone to breakage.
        '';
      };
    };

    system.name = mkOption {
      type = types.str;
      default = if config.networking.hostName == "" then "unnamed" else config.networking.hostName;
      defaultText = literalExpression ''
        if config.networking.hostName == ""
        then "unnamed"
        else config.networking.hostName;
      '';
      description = ''
        The name of the system used in the {option}`system.build.toplevel` derivation.

        That derivation has the following name:
        `"nixos-system-''${config.system.name}-''${config.system.nixos.label}"`
      '';
    };

    system.includeBuildDependencies = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether to include the build closure of the whole system in
        its runtime closure.  This can be useful for making changes
        fully offline, as it includes all sources, patches, and
        intermediate outputs required to build all the derivations
        that the system depends on.

        Note that this includes _all_ the derivations, down from the
        included applications to their sources, the compilers used to
        build them, and even the bootstrap compiler used to compile
        the compilers. This increases the size of the system and the
        time needed to download its dependencies drastically: a
        minimal configuration with no extra services enabled grows
        from ~670MiB in size to 13.5GiB, and takes proportionally
        longer to download.
      '';
    };

  };

  config = {
    assertions = [
      {
        assertion = config.system.copySystemConfiguration -> !lib.inPureEvalMode;
        message = "system.copySystemConfiguration is not supported with flakes";
      }
    ];

    system.systemBuilderCommands =
      optionalString config.system.copySystemConfiguration ''
        ln -s '${import (modulesPath + "/../lib/from-env.nix") "NIXOS_CONFIG" <nixos-config>}' \
          "$out/configuration.nix"
      ''
      + optionalString (config.system.forbiddenDependenciesRegexes != [ ]) (
        lib.concatStringsSep "\n" (
          map (regex: ''
            if [[ ${regex} != "" && -n $closureInfo ]]; then
              if forbiddenPaths="$(grep -E -- "${regex}" $closureInfo/store-paths)"; then
                echo -e "System closure $out contains the following disallowed paths:\n$forbiddenPaths"
                exit 1
              fi
            fi
          '') config.system.forbiddenDependenciesRegexes
        )
      );

    system.systemBuilderArgs = {

      installBootLoader = config.system.build.installBootLoader;
      distroId = config.system.nixos.distroId;

      preSwitchCheck = lib.mkIf (
        config.system.preSwitchChecks != { }
      ) config.system.preSwitchChecksScript;

      passedChecks = concatStringsSep " " config.system.checks;
    }
    // lib.optionalAttrs (config.i18n.glibcLocales != null) {
      localeArchive = "${config.i18n.glibcLocales}/lib/locale/locale-archive";
    }
    // lib.optionalAttrs (config.system.forbiddenDependenciesRegexes != [ ]) {
      closureInfo = pkgs.closureInfo {
        rootPaths = [
          (config.system.build.toplevel.overrideAttrs (_: {
            extraDependencies = [ ];
            closureInfo = null;
          }))
        ];
      };
    };

    system.build.toplevel =
      if config.system.includeBuildDependencies then systemWithBuildDeps else system;

  };

}
