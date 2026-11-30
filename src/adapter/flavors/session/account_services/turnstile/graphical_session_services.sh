services_directory="$XDG_RUNTIME_DIR/service"
for service in "$services_directory"/*/; do
  if [ -e "$service/session" ]; then
    environment="$service/env"
    rm --recursive --force "$environment"
    mkdir --parents "$environment"
    while IFS= read -r -d '' entry; do
      printf '%s' "${entry#*=}" > "$environment/${entry%%=*}"
    done < <(env --null)
    sv up "$service"
  fi
done
