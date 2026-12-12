if [[ "$#" -gt 0 ]]; then
  tv files --input "$1"
else
  tv files
fi
