set -euo pipefail
signature_magic="~Module signature appended~"
module_directory="$out/lib/modules/$module_version"
mkdir --parents "$out/lib/modules"
cp --recursive --dereference "$module_tree/lib/modules/$module_version" "$out/lib/modules/"
chmod --recursive u+w "$out"
openssl req -new -nodes -utf8 -sha512 -days 36500 -batch -x509 \
  -config "$key_configuration" -outform DER \
  -out signature_certificate.der -keyout signature_key.pem
export signature_magic sign_program
signature_renewal() {
  module="$1"
  plain_module="$module"
  if [ "${module%.xz}" != "$module" ]; then
    plain_module="${module%.xz}"
    xz --decompress "$module"
  fi
  module_size=$(stat --format %s "$plain_module")
  trailer=$(tail --bytes 28 "$plain_module" | tr --delete '\n\0')
  if [ "$trailer" = "$signature_magic" ]; then
    signature_length=$(od --address-radix n --format u1 \
      --skip-bytes $((module_size - 32)) --read-bytes 4 "$plain_module" |
      awk '{ print $1 * 16777216 + $2 * 65536 + $3 * 256 + $4 }')
    truncate --size $((module_size - 40 - signature_length)) "$plain_module"
  fi
  "$sign_program" sha512 signature_key.pem signature_certificate.der "$plain_module"
  if [ "$plain_module" != "$module" ]; then
    xz --check=crc32 --lzma2=dict=1MiB "$plain_module"
  fi
}
export -f signature_renewal
find "$module_directory" -type f \( -name '*.ko' -o -name '*.ko.xz' \) -print0 |
  xargs --null --max-procs "$NIX_BUILD_CORES" --max-args 1 \
    bash -c 'signature_renewal "$1"' signature_renewal
cp signature_certificate.der "$module_directory/modules.cer"
rm signature_key.pem
