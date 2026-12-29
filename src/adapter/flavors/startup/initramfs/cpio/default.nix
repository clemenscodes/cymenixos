{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) absent_pools field_values invocation_program;
  inherit (builtins)
    concatMap
    elem
    filter
    head
    length
    sort
    tail
    ;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  module_settings = structure "cpio modules" {
    start = structure.list_field type.text;
    demand = structure.list_field type.text;
  };
  inherit (cymenixos.packages)
    runtimeShellPackage
    busybox
    callPackage
    coreutils
    emptyDirectory
    kmod
    lib
    makeInitrdNG
    makeModulesClosure
    symlinkJoin
    util-linux
    ;
  inherit (lib) unique;
  mount = arguments: process.invocation "${util-linux}/bin/mount" arguments;
  directory_invocation =
    arguments: process.invocation "${coreutils}/bin/mkdir" arguments;
  base_invocations = [
    (directory_invocation [
      "--parents"
      "/dev"
      "/proc"
      "/sys"
      "/run"
      "/sysroot"
    ])
    (mount [
      "--types"
      "devtmpfs"
      "devtmpfs"
      "/dev"
    ])
    (mount [
      "--types"
      "proc"
      "proc"
      "/proc"
    ])
    (mount [
      "--types"
      "sysfs"
      "sysfs"
      "/sys"
    ])
  ];
  root_mount_point_invocation = directory_invocation [
    "--parents"
    "/sysroot/dev"
    "/sysroot/proc"
    "/sysroot/sys"
    "/sysroot/run"
  ];
  module_program = "${kmod}/bin/modprobe";
  flavor_overlay = callPackage ./flavor_overlay { };
  overlay_invocation =
    process.invocation "${flavor_overlay}/bin/flavor-overlay"
      [ ];
  stage_ranks = {
    presence = 0;
    opening = 1;
    assembly = 2;
  };
  work_rank = work: length work.location * 3 + stage_ranks.${work.stage};
  enclosing_order = first: second: work_rank first < work_rank second;
  work_invocations = work: work.invocations;
  content_source = content: { source = content; };
  file_content = file: {
    inherit (file) source;
    target = file.path;
  };
  rescue_shell = cymenixos.linux.rescue_shell.program;
  rescue_invocation =
    rescue: if rescue == null then null else process.invocation rescue_shell [ ];
  rescue_contents =
    rescue: if rescue == null then [ ] else [ { source = rescue_shell; } ];
in
adapter {
  port = ports.flavors.startup.initramfs;
  name = "cpio";
  kernel_interfaces = [ "linux" ];
  realizations = [ "initramfs" ];
  dependencies.realizations = {
    early = type.realizations "early" channels.early;
    kernel = type.realizations "kernel" channels.kernel;
  };
  settings = structure "cpio" {
    modules = structure.field module_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.early;
      offered_modules = kind: field_values [ "modules" kind ] receptions;
      start_modules = [
        "overlay"
      ]
      ++ settings.modules.start
      ++ offered_modules "start";
      demand_modules = settings.modules.demand ++ offered_modules "demand";
      kernel_work = head dependencies.realizations.kernel;
      module_names = unique start_modules;
      demand_module_names = unique demand_modules;
      early_offers = dependencies.realizations.early;
      dispensable_pools = absent_pools.dispensable_pools early_offers;
      offer_pool = offer: offer.entry_names.pool or null;
      required_offer = offer: !(elem (offer_pool offer) dispensable_pools);
      required_receptions = cymenixos.linux.offer_values (
        filter required_offer early_offers
      );
      early_invocations = phase: field_values [ "phases" phase ] required_receptions;
      work_pool = work: if work.location == [ ] then null else head work.location;
      required_work = work: !(elem (work_pool work) dispensable_pools);
      firmware_packages = field_values [ "firmware" ] receptions;
      firmware_source =
        if firmware_packages == [ ] then
          emptyDirectory
        else
          symlinkJoin {
            name = "initramfs-firmware-source";
            paths = firmware_packages;
          };
      modules_closure = makeModulesClosure {
        kernel = kernel_work.value.modules;
        rootModules = module_names ++ demand_module_names;
        firmware = firmware_source;
        allowMissing = false;
      };
      firmware_directory = callPackage ./firmware_directory {
        inherit modules_closure;
      };
      module_invocation =
        module_name:
        process.invocation module_program [
          "--dirname"
          "${modules_closure}"
          module_name
        ];
      module_invocations = map module_invocation module_names;
      block_device_works = sort enclosing_order (
        field_values [ "phases" "block_device" ] receptions
      );
      block_device_invocations = concatMap work_invocations (
        filter required_work block_device_works
      );
      pool_invocations =
        pool:
        let
          pool_work = work: work_pool work == pool;
          pool_offers = filter (offer: offer_pool offer == pool) early_offers;
          pool_receptions = cymenixos.linux.offer_values pool_offers;
        in
        concatMap work_invocations (filter pool_work block_device_works)
        ++ field_values [ "phases" "mounts" ] pool_receptions;
      pool_invocation =
        pool:
        absent_pools.pool_invocation {
          inherit pool;
          invocations = pool_invocations pool;
          mount_points = absent_pools.pool_mount_points early_offers pool;
          root = "/sysroot";
        };
      work_presence = pool: pool_invocations pool != [ ];
      covered_invocations = map pool_invocation (
        filter work_presence dispensable_pools
      );
      covered_contents = map content_source (
        map (invocation: (head (tail invocation.arguments)).text) covered_invocations
      );
      nested_invocations = concatMap pool_invocations dispensable_pools;
      offered_invocations =
        early_invocations "console"
        ++ early_invocations "devices"
        ++ block_device_invocations
        ++ early_invocations "resumption"
        ++ early_invocations "root"
        ++ early_invocations "mounts"
        ++ early_invocations "persistence"
        ++ covered_invocations;
      completion_invocations = early_invocations "completion";
      init = invocation_program.executable {
        name = "init";
        invocations =
          base_invocations
          ++ module_invocations
          ++ offered_invocations
          ++ [
            root_mount_point_invocation
            overlay_invocation
          ]
          ++ completion_invocations;
        handoff = {
          program = "${util-linux}/bin/switch_root";
          arguments = [
            (process.argument.text "/sysroot")
            (process.argument.kernel_parameter "init")
          ];
        };
        rescue = rescue_invocation node.rescue;
      };
      fixed_contents = [
        {
          source = init;
          target = "/init";
        }
        { source = runtimeShellPackage; }
        { source = coreutils; }
        { source = util-linux; }
        { source = kmod; }
        { source = busybox; }
      ]
      ++ rescue_contents node.rescue
      ++ [
        { source = modules_closure; }
        {
          source = "${modules_closure}/lib/modules";
          target = "/lib/modules";
        }
        {
          source = firmware_directory;
          target = "/lib/firmware";
        }
        {
          source = module_program;
          target = "/sbin/modprobe";
        }
      ];
      invocation_content = invocation: { source = invocation.program; };
      invocation_contents = map invocation_content (
        offered_invocations
        ++ nested_invocations
        ++ [ overlay_invocation ]
        ++ completion_invocations
      );
      content_paths = field_values [ "contents" ] receptions;
      offered_files = map file_content (field_values [ "files" ] receptions);
      offered_contents = map content_source content_paths;
      initrd = makeInitrdNG {
        compressor = "zstd";
        prepend = field_values [ "prepended_archives" ] receptions;
        contents =
          fixed_contents
          ++ invocation_contents
          ++ covered_contents
          ++ offered_contents
          ++ offered_files;
      };
    in
    {
      interface = {
        image = "${initrd}/initrd";
        modules = unique (module_names ++ demand_module_names);
        realization.initramfs = [ { modules = "${modules_closure}"; } ];
      };
    };
}
