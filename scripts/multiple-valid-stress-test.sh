#!/bin/bash
# Shortcut for: stress-test.sh --validator
exec "$(dirname "${BASH_SOURCE[0]}")/stress-test.sh" --validator "$@"
