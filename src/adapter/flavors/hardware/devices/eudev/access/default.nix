{ lib }:
let
  inherit (builtins)
    attrNames
    concatMap
    filter
    listToAttrs
    ;
  inherit (lib) concatMapStrings optional unique;
  device_rule = match: group: { inherit match group; };
  card_match = ''SUBSYSTEM=="drm", KERNEL=="card*|renderD*"'';
  joystick_match = ''SUBSYSTEM=="input", ENV{ID_INPUT_JOYSTICK}=="?*"'';
  serial_kernels = "ttyS[0-9]*|ttyUSB[0-9]*|ttyACM[0-9]*";
  serial_match = ''SUBSYSTEM=="tty", KERNEL=="${serial_kernels}"'';
  virtualization_match = ''KERNEL=="kvm|vhost-net|vhost-vsock"'';
  resource_manager_match = ''SUBSYSTEM=="tpmrm", KERNEL=="tpmrm[0-9]*"'';
  kinds = {
    graphics = [ (device_rule card_match "render") ];
    audio = [ (device_rule ''SUBSYSTEM=="sound"'' "audio") ];
    camera = [
      (device_rule ''SUBSYSTEM=="video4linux"'' "video")
      (device_rule ''SUBSYSTEM=="media"'' "video")
    ];
    game_controller = [ (device_rule joystick_match "game_controller") ];
    serial_port = [ (device_rule serial_match "dialout") ];
    hardware_virtualization = [ (device_rule virtualization_match "kvm") ];
    trusted_platform_module = [ (device_rule resource_manager_match "tss") ];
  };
  rule_group = rule: rule.group;
  contributed_kind =
    device_kind:
    let
      kind_rule = match: device_rule match device_kind.name;
    in
    {
      inherit (device_kind) name;
      value = map kind_rule device_kind.matches;
    };
  kind_table =
    device_kinds: kinds // listToAttrs (map contributed_kind device_kinds);
  mode_line = rule: ''${rule.match}, GROUP="${rule.group}", MODE="0660"'' + "\n";
  marker_line = marker: rule: ''${rule.match}, TAG+="${marker}"'' + "\n";
  access_kind_name = access: access.kind_name;
  access_markers =
    access: optional (access.session_marker != null) access.session_marker;
in
{
  outcome =
    { accesses, device_kinds }:
    let
      table = kind_table device_kinds;
      kind_rules = kind_name: table.${kind_name};
      rules = concatMap kind_rules (attrNames table);
      known_access = access: table ? ${access.kind_name};
      unknown_access = access: !(known_access access);
      access_lines =
        access:
        let
          access_kind_rules = kind_rules access.kind_name;
          marker_lines = marker: concatMapStrings (marker_line marker) access_kind_rules;
        in
        concatMapStrings marker_lines (access_markers access);
      access_memberships =
        access:
        let
          access_groups = unique (map rule_group (kind_rules access.kind_name));
          account_memberships =
            account:
            let
              membership = group: { inherit group account; };
            in
            map membership access_groups;
        in
        concatMap account_memberships access.accounts;
      known_accesses = filter known_access accesses;
      unknown_accesses = filter unknown_access accesses;
      mode_text = concatMapStrings mode_line rules;
      marker_text = concatMapStrings access_lines known_accesses;
      memberships = concatMap access_memberships known_accesses;
    in
    {
      groups = unique (map rule_group rules);
      text = mode_text + marker_text;
      memberships = unique memberships;
      unknown_kind_names = unique (map access_kind_name unknown_accesses);
    };
}
