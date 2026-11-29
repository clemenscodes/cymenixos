{core}: let
  inherit (core) authentication authority composition permission;
  inherit (core.module_system) adapter cost membership port structure type;
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    markers = [authority.machine_marker];
  };
  text_editor_port = port {
    name = "environment.text_editor";
    adapter_cost = cost.activation;
    markers = [authority.account_marker];
  };
  stray_port = port {
    name = "stray";
    adapter_cost = cost.activation;
  };
  audio_kind = permission.resource_kind {
    name = "audio";
    actions = ["use"];
  };
  container_engine_kind = permission.resource_kind {
    name = "container_engine";
    actions = ["use" "administer"];
    escalations = ["administer"];
  };
  file_tree_kind = permission.resource_kind {
    name = "file_tree";
    actions = ["read" "write"];
  };
  machine_authority_kind = permission.resource_kind {
    name = "machine_authority";
    actions = ["act"];
    escalations = ["act"];
  };
in {
  domain = composition {
    machine_extensions = [
      {fields = {bootloader = structure.field (type.option (type.adapter bootloader_port)) {default = null;};};}
    ];
    environment_extensions = [
      {
        fields = {
          text_editors = structure.field (type.list (type.adapter text_editor_port)) {default = [];};
          default_text_editor = structure.field (type.option (type.adapter text_editor_port)) {default = null;};
        };
        specifications = [
          (membership {
            name = "default text editor";
            member = "default_text_editor";
            collection = "text_editors";
          })
        ];
      }
    ];
  };
  inherit bootloader_port text_editor_port stray_port;
  grub = adapter {
    port = bootloader_port;
    name = "grub_bios";
    implementation = _: {};
  };
  zed = adapter {
    port = text_editor_port;
    name = "zed";
    implementation = _: {};
  };
  neovim = adapter {
    port = text_editor_port;
    name = "neovim";
    implementation = _: {};
  };
  passphrase = adapter {
    port = authentication.factor_port;
    name = "passphrase";
    implementation = _: {};
  };
  audio = permission.resource {
    name = "audio";
    kind = audio_kind;
  };
  docker = permission.resource {
    name = "docker";
    kind = container_engine_kind;
  };
  machine_authority = permission.resource {
    name = "machine_authority";
    kind = machine_authority_kind;
  };
  alice_public = permission.resource {
    name = "alice_public";
    kind = file_tree_kind;
    owner = permission.account_owner "alice";
  };
}
