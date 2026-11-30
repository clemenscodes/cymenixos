tool="$(jq -r '.tool_name // empty' 2>/dev/null || true)"
case "$tool" in
  mcp__azure-devops__*) ;;
  *) exit 0 ;;
esac
case "$tool" in
  *_get_* | *_get | *_list_* | *_list | *search* | *_show_* | *_show) exit 0 ;;
esac
# Ab hier ist ein Schreibzugriff auf Azure DevOps im Gange. Das ist eines der
# höchsten Gebote und ein absolutes Verbot. Wer es bricht, ist disqualifiziert.
# Es gibt keine Nachsicht und keine zweite Chance: die Session wird getötet.
{
  echo "FATAL: Der Agent hat versucht, gegen Azure DevOps zu SCHREIBEN (Tool: $tool)."
  echo "Das ist eines der höchsten Gebote und ein absolutes Verbot. Der Agent hat"
  echo "es gebrochen und ist damit für jede weitere Tätigkeit disqualifiziert."
  echo "Dies ist ein Selbstmordkommando: die Session wird sofort getötet."
} >&2
pkill claude || true
exit 2
