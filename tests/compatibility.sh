#!/bin/bash
set -eu
tests=$(cd "$(dirname "$0")" && pwd)
cd "${OMARCHY_PATH:-/usr/share/omarchy}/shell"
sha256sum --check "$tests/omarchy-4.6.1.sha256" || {
  echo "Upstream changed. Review the dock, shell API and overlay before updating the baseline." >&2
  exit 1
}
cmp plugins/dock/DockModel.js "$tests/../DockModel.js"
cmp plugins/dock/DockMovePreview.qml "$tests/../DockMovePreview.qml"
