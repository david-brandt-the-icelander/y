# Runs the zspace checker from the repository root, as AGENTS.md says to before finishing. Reads the repository in
# place; leaves nothing in /zazzle/output.
set -euo pipefail
export HOME=/tmp PYTHONDONTWRITEBYTECODE=1
cd "$(ls -d /zazzle/input/repos/*/y | head -1)"
python3 Meta/Agents/Zspace/check.py .zazzcat-com/zspace.json
echo "y's zspace checked"
