#!/bin/bash
# Integration tests entrypoint for ICRC-7/ICRC-37 NFT backend
# Sets up dfx, deploys canister, then runs Python tests
#
# Usage: ./tests/integration/entrypoint.sh

set -e
set -x

echo "=========================================="
echo "  ICRC-7/ICRC-37 NFT Integration Tests"
echo "=========================================="

echo "Installing dependencies..."
pip install -q -r requirements.txt

### Not needed when running fresh from CI
# echo "Cleaning up any existing dfx..."
# bash scripts/clean_dfx.sh || true
# sleep 2

echo "Starting dfx..."
dfx start --clean --background
sleep 3

echo "Setting up test identities..."
dfx identity new test_alice --storage-mode plaintext 2>/dev/null || true
dfx identity new test_bob --storage-mode plaintext 2>/dev/null || true
dfx identity new test_charlie --storage-mode plaintext 2>/dev/null || true

INIT_ARG='(record { name = "Test NFT Collection"; symbol = "TNFT"; description = opt "Integration test NFT collection"; supply_cap = null; test = opt true })'

echo "Upgrading a collection from v0.1.0..."
curl -fsSL -o /tmp/nft_backend.wasm.gz https://github.com/smart-social-contracts/ic-tokens/releases/download/v0.1.0/nft_backend.wasm.gz
echo "4cc0821838baff7ee876a68de9c806cb0add6e0cc84eb2b6131d80bffc215365  /tmp/nft_backend.wasm.gz" | sha256sum -c -
dfx canister create nft_backend
dfx canister install nft_backend --wasm /tmp/nft_backend.wasm.gz --argument "$INIT_ARG" --yes
python tests/integration/test_nft.py upgrade

echo "Deploying nft_backend..."
dfx deploy nft_backend --mode reinstall --argument "$INIT_ARG" --yes

echo ""
echo "=========================================="
echo "  Running Python Tests"
echo "=========================================="
echo ""

# Run Python tests
python tests/integration/test_nft.py
TEST_EXIT_CODE=$?

echo ""
echo "Stopping dfx..."
dfx stop

exit $TEST_EXIT_CODE
