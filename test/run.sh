#!/bin/sh
# Builds the test image and runs the tests on the sources of this checkout.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)

docker build -t jacobi-svd-test "$repo/test"
docker run --rm --network none --user "$(id -u):$(id -g)" -v "$repo:/repo:ro" \
    jacobi-svd-test python3 -B /repo/test/run_tests.py
