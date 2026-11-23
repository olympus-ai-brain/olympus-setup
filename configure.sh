#!/bin/bash
# Save an Olympus key in ~/.olympus/credentials, the way `aws configure` saves AWS keys.
#
#   ./configure.sh                    asks for the key of profile [default]
#   ./configure.sh --profile acme     another profile (pick it with OLYMPUS_PROFILE=acme)
#   echo olk_... | ./configure.sh     reads the key from stdin
#
# The file is INI, one section per profile:
#
#   [default]
#   api_key = olk_...
#
# It is written with mode 600 in a 700 folder. Other profiles and lines are kept; the profile's
# api_key is replaced. OLYMPUS_SHARED_CREDENTIALS_FILE changes where the file is.
set -euo pipefail

usage() { sed -n '2,6s/^# \{0,1\}//p' "$0"; }

profile="${OLYMPUS_PROFILE:-default}"
while [ $# -gt 0 ]; do
  case "$1" in
    --profile) [ $# -ge 2 ] || { usage >&2; exit 2; }; profile="$2"; shift 2 ;;
    --profile=*) profile="${1#*=}"; shift ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
case "$profile" in
  '' | *[!A-Za-z0-9_.-]*) echo "profile names use letters, digits, '.', '_' and '-'" >&2; exit 2 ;;
esac

file="${OLYMPUS_SHARED_CREDENTIALS_FILE:-$HOME/.olympus/credentials}"
dir=$(dirname "$file")

# Read the key without echoing it, and without it ever being an argument of a command.
if [ -t 0 ]; then
  printf 'Olympus API key for profile [%s]: ' "$profile" >&2
  IFS= read -rs key || key=""
  echo >&2
else
  IFS= read -r key || true
fi
key=${key//[[:space:]]/}
if [ -z "$key" ]; then
  echo "no key given; nothing changed" >&2
  exit 1
fi
case "$key" in
  olk_*) ;;
  *) echo "warning: Olympus keys start with olk_; saving it anyway" >&2 ;;
esac

umask 077
mkdir -p "$dir"
chmod 700 "$dir"
tmp=$(mktemp "$dir/.credentials.XXXXXX")
trap 'rm -f "$tmp"' EXIT

# Copy the file, dropping the profile's old api_key and writing the new one right after its
# header; a profile that is not there yet goes at the end.
written=0
section=""
if [ -f "$file" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    t=${line//[[:space:]]/}
    case "$t" in
      '['*']')
        section=${t#\[}; section=${section%\]}
        printf '%s\n' "$line"
        if [ "$section" = "$profile" ] && [ "$written" = 0 ]; then
          printf 'api_key = %s\n' "$key"
          written=1
        fi
        continue ;;
      api_key=*) [ "$section" = "$profile" ] && continue ;;
    esac
    printf '%s\n' "$line"
  done < "$file" > "$tmp"
fi
if [ "$written" = 0 ]; then
  {
    [ -s "$tmp" ] && echo
    printf '[%s]\napi_key = %s\n' "$profile" "$key"
  } >> "$tmp"
fi

chmod 600 "$tmp"
mv "$tmp" "$file"
trap - EXIT
echo "Saved the key of profile [$profile] in $file"
