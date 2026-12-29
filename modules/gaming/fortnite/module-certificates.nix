{
  runCommand,
  moduleTrees,
}:
runCommand "signed-module-certificates" {inherit moduleTrees;} ''
  for tree in $moduleTrees; do
    cd "$tree"
    find lib/modules -path '*/extramodules/*.ko*' | while read -r module; do
      mkdir --parents "$out/$(dirname "$module")"
      touch "$out/''${module%.ko*}.ko.cer"
    done
    for release in lib/modules/*; do
      mkdir --parents "$out/$release"
      touch "$out/$release/modules.cer"
    done
  done
''
