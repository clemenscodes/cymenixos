{ cymenixos, ... }:
cymenixos.family {
  pool = ''
    pool_presence() {
      local pool_listing
      if pool_listing=$(zpool list -H -o name "$1" 2>&1); then
        return 0
      fi
      if [[ "$pool_listing" == *"no such pool"* ]]; then
        return 1
      fi
      echo "zfs: $pool_listing" >&2
      exit 1
    }
  '';
  dataset = ''
    dataset_presence() {
      local dataset_listing
      if dataset_listing=$(zfs list -H -t all -o name "$1" 2>&1); then
        return 0
      fi
      if [[ "$dataset_listing" == *"does not exist"* ]]; then
        return 1
      fi
      echo "zfs: $dataset_listing" >&2
      exit 1
    }
  '';
}
