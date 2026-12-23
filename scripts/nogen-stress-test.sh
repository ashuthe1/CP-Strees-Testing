#!/bin/bash
# Shortcut for: stress-test.sh --no-gen
exec "$(dirname "${BASH_SOURCE[0]}")/stress-test.sh" --no-gen "$@"
