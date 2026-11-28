# The body of the ingame mise task: packages quirks (the shipped build and the test-no-keep-alive build) and modmanager,
# then runs them in game through amml's mod-neutral runner (`mise run ingame-run`, see docs/ingame.md in amml). The
# runner plays one game, so this script calls it twice with the same steps file (scripts/ingame-steps.sh):
#   run A, the shipped build: the link, the setting, the first keep-alive fire and the loader's note_activity result;
#   run B, the test-no-keep-alive build: no input for --idle-seconds, the idle-screen ask refused.
# QUIRKS_RUN (a or b) and QUIRKS_IDLE_SECONDS tell the steps file which run it is in.
set -e
amml="${usage_amml:-${AMML_DIR:-../amml}}"
[ -f "$amml/scripts/ingame-run.sh" ] || { echo "no amml checkout at '$amml' (--amml, else AMML_DIR, else ../amml)"; exit 1; }
amml="$(cd "$amml" && pwd -P)"
modmanager="${usage_modmanager:-${AMML_MODMANAGER_DIR:-../modmanager}}"
[ -f "$modmanager/mise.toml" ] || { echo "no modmanager checkout at '$modmanager' (--modmanager, else AMML_MODMANAGER_DIR, else ../modmanager)"; exit 1; }
modmanager="$(cd "$modmanager" && pwd -P)"
instance="${usage_instance:?--instance is required}"
idle_seconds="${usage_idle_seconds:-1080}"
case "$idle_seconds" in ''|*[!0-9]*) echo "--idle-seconds must be a whole number, got '$idle_seconds'"; exit 1 ;; esac

mise run package
mise run package-test-no-keep-alive
mise --cd "$modmanager" run package

rc=0
echo "--- run A: the shipped build"
QUIRKS_RUN=a QUIRKS_IDLE_SECONDS="$idle_seconds" mise --cd "$amml" run ingame-run -- \
  --instance "$instance" --name quirks-a --world-copy quirks \
  --mod "$PWD/dist/@alaydriem/quirks" --mod "$modmanager/dist/@amml/modmanager" \
  --steps "$PWD/scripts/ingame-steps.sh" || rc=$?

if [ -z "${usage_skip_idle:-}" ]; then
  echo "--- run B: the test-no-keep-alive build, no input for up to $idle_seconds s"
  QUIRKS_RUN=b QUIRKS_IDLE_SECONDS="$idle_seconds" mise --cd "$amml" run ingame-run -- \
    --instance "$instance" --name quirks-b --world-copy quirks \
    --mod "$PWD/dist-test/@alaydriem/quirks" --mod "$modmanager/dist/@amml/modmanager" \
    --steps "$PWD/scripts/ingame-steps.sh" || rc=$?
else
  echo "FAIL run B skipped (--skip-idle): the idle-screen refusal is not proven by this run"
  rc=1
fi
exit "$rc"
