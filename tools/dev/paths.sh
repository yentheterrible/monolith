scripts="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$scripts/../.." && pwd)"
infra="${MONOLITH_DEV_HOME:-$repo/.dev-tools/workspace}"
if [[ "$infra" != /* ]]; then
  infra="$PWD/$infra"
fi
