#!/bin/bash
# Stress tests code/solution.cpp. Works on Mac and Linux, from any folder.

show_help() {
    cat <<'EOF'
Usage: stress-test.sh [options] [num_tests]

  num_tests        Number of tests to generate (default: 100)
  -n, --no-gen     Rerun the inputs already in tests/input
  -v, --validator  Check with anypossible_validator.cpp instead of bruteforce.cpp
                   (for problems with many valid answers)
  -a, --all        Keep going after a failure
  -d, --debug      Build with address and undefined behaviour sanitizers
  -s, --seed N     Generate the same tests as an earlier run
  -t, --time N     Time limit per test in seconds (default: 6)
  -h, --help       Show this help

Exit code: 0 = all passed, 1 = a test failed, 2 = could not run
EOF
}

die() { echo "Error: $*" >&2; exit 2; }
is_number() { [[ "$1" =~ ^[0-9]+$ ]]; }

num_tests=100; generate=1; validator=0; run_all=0; debug=0; time_limit=6
seed=$(( (RANDOM << 15) | RANDOM ))

while [ $# -gt 0 ]; do
    case "$1" in
        -n|--no-gen) generate=0 ;;
        -v|--validator) validator=1 ;;
        -a|--all) run_all=1 ;;
        -d|--debug) debug=1 ;;
        -s|--seed) is_number "$2" || die "--seed needs a number"; seed=$2; shift ;;
        -t|--time) is_number "$2" && [ "$2" -gt 0 ] || die "--time needs a number of seconds"; time_limit=$2; shift ;;
        -h|--help) show_help; exit 0 ;;
        *) is_number "$1" && [ "$1" -gt 0 ] || die "unknown option '$1' (see --help)"; num_tests=$1 ;;
    esac
    shift
done

# All paths below are relative to scripts/
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 2
[ -f .env ] && source ./.env

# Homebrew may be missing from PATH when started from an editor
[ -d /opt/homebrew/bin ] && PATH="$PATH:/opt/homebrew/bin"

# --- Find the compiler and timeout command ---
if [ -z "$CXX" ]; then
    if [ "$(uname)" = Darwin ]; then
        # Plain g++ on Mac is clang, which has no bits/stdc++.h
        CXX=$(compgen -c g++- | grep -E '^g\+\+-[0-9]+$' | sort -t- -k2 -rn | head -1)
        [ -n "$CXX" ] || die "GCC not found. Install it with: brew install gcc"
    else
        CXX=g++
    fi
fi
command -v "$CXX" >/dev/null || die "compiler '$CXX' not found"

TIMEOUT=$(command -v gtimeout || command -v timeout) ||
    die "timeout not found. On Mac, install it with: brew install coreutils"

flags=(-std="${CXX_STD:-c++20}" -O2)
[ $debug = 1 ] && flags+=(-g -fsanitize=address,undefined -fno-sanitize-recover=all)

# --- Setup ---
EXEC=../code/exec
INPUT=../tests/input
ACTUAL=../tests/actual_output
EXPECTED=../tests/expected_output
FAILED=../tests/failed
mkdir -p $EXEC $INPUT $ACTUAL $EXPECTED $FAILED ../logs/checker_logs ../logs/test_logs

GREEN='\033[0;32m'; RED='\033[0;31m'; NC='\033[0m'

if [ $validator = 1 ]; then sources=(solution anypossible_validator)
else sources=(solution bruteforce checker); fi
[ $generate = 1 ] && sources+=(test_gen)

# Compile everything in parallel
echo "Compiling with $CXX..."
pids=()
for name in "${sources[@]}"; do
    "$CXX" "${flags[@]}" "../code/$name.cpp" -o "$EXEC/$name" &
    pids+=($!)
done
for i in "${!pids[@]}"; do
    wait "${pids[$i]}" || compile_failed="$compile_failed ${sources[$i]}.cpp"
done
[ -z "$compile_failed" ] || die "failed to compile:$compile_failed"

clean() { find "$@" -type f ! -name .gitkeep -delete; }
clean ../logs $ACTUAL
if [ $generate = 1 ]; then
    clean $INPUT $EXPECTED
    echo "Generating $num_tests tests (seed $seed)"
    $EXEC/test_gen "$num_tests" "$seed" || die "test_gen failed"
fi

# --- Run ---
# run <program> <input> <output>: sets $verdict to OK, TLE or RE
run() {
    "$TIMEOUT" "$time_limit" "$1" < "$2" > "$3" 2> "$stderr_log"
    local code=$?
    case $code in
        0) verdict=OK ;;
        124) verdict="TLE (over ${time_limit}s)" ;;
        *) verdict="RE (exit code $code)" ;;
    esac
}

passed=0; failed=0; first_failure=
while IFS= read -r input; do
    [ -n "$input" ] || continue
    name=$(basename "$input" .txt)
    actual="$ACTUAL/${name}_actual.txt"
    expected="$EXPECTED/${name}_expected.txt"
    checker_log="../logs/checker_logs/${name}_checker_log.txt"
    stderr_log="../logs/test_logs/${name}_stderr.txt"
    test_log="../logs/test_logs/${name}_log.txt"

    # With --no-gen, an expected output that already exists is used as is
    if [ $validator = 0 ] && [ ! -f "$expected" ]; then
        run $EXEC/bruteforce "$input" "$expected"
        if [ "$verdict" != OK ]; then
            rm -f "$expected"
            cat "$stderr_log" >&2
            die "bruteforce: $verdict on $name (${input#../})"
        fi
    fi

    run $EXEC/solution "$input" "$actual"
    if [ "$verdict" = OK ]; then
        if [ $validator = 1 ]; then
            # The validator must print "Valid" and exit with 0
            "$TIMEOUT" "$time_limit" $EXEC/anypossible_validator "$input" "$actual" > "$checker_log" 2>&1 &&
                grep -q '^Valid' "$checker_log" || verdict=WA
        else
            $EXEC/checker "$actual" "$expected" > "$checker_log" 2>&1
            case $? in
                0) ;;
                1) verdict=WA ;;
                *) cat "$checker_log" >&2; die "checker failed on $name" ;;
            esac
        fi
    fi

    {
        echo "Test $name: $verdict"
        echo; echo "Input:"; cat "$input"
        if [ $validator = 0 ]; then echo; echo "Expected Output:"; cat "$expected"; fi
        echo; echo "Actual Output:"; cat "$actual"
        if [ -s "$checker_log" ]; then echo; echo "Checker:"; cat "$checker_log"; fi
        if [ -s "$stderr_log" ]; then echo; echo "Stderr:"; cat "$stderr_log"; fi
    } > "$test_log"

    if [ "$verdict" = OK ]; then
        passed=$((passed + 1))
        continue
    fi

    failed=$((failed + 1))
    echo -e "Test $name: ${RED}$verdict${NC}"
    if [ -z "$first_failure" ]; then
        first_failure=$name
        # Kept across runs, unlike tests/input
        saved="$FAILED/$(date +%Y%m%d_%H%M%S)_$name.txt"
        cp "$input" "$saved"
        echo; head -c 3000 "$test_log"; echo
        echo "Input saved to ${saved#../}"
    fi
    [ $run_all = 1 ] || break
done < <(find $INPUT -type f -name '*.txt' | sort -V)

# --- Summary ---
total=$((passed + failed))
[ $total -gt 0 ] || die "no .txt files in tests/input"
if [ $failed -gt 0 ]; then
    echo -e "${RED}$failed failed, $passed passed.${NC}"
    [ $generate = 1 ] && echo "Same tests again: scripts/stress-test.sh --seed $seed $num_tests"
    exit 1
fi
echo -e "${GREEN}All $total tests passed!${NC}"
