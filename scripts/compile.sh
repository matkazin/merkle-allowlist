#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUT=${1:-$ROOT/out}

mkdir -p "$OUT"
solc --bin --abi --optimize --overwrite -o "$OUT" "$ROOT/src/MerkleAllowlist.sol"

echo "compiled MerkleAllowlist into $OUT"
echo "abi: $OUT/MerkleAllowlist.abi"
echo "bin: $OUT/MerkleAllowlist.bin"
