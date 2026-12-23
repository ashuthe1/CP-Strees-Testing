# Stress Testing Setup for Competitive Programming

Runs your solution on many small random tests and compares it with a brute force. Works on Mac and Linux.

## Install

Mac:

```bash
brew install gcc coreutils
```

Linux (Debian/Ubuntu):

```bash
sudo apt install g++
```

The scripts use the newest `g++-N` on Mac and `g++` on Linux. To use another compiler, set `CXX` in `scripts/.env`.

## Use

1. Write your solution in `code/solution.cpp`.
2. Write a slow but correct one in `code/bruteforce.cpp`.
3. Edit `generate_test()` in `code/test_gen.cpp` to match the problem's input. Keep the limits small. The generator prints the number of test cases (1) as the first line. Set `testCases` to 0 if the problem doesn't have that line.
4. Run, from any folder:

```bash
scripts/stress-test.sh
```

It stops at the first failing test, prints it, and saves its input in `tests/failed`.

| Command | What it does |
|---|---|
| `stress-test.sh 500` | Run 500 tests (default 100) |
| `stress-test.sh --all` | Keep going after a failure |
| `stress-test.sh --debug` | Also catch out-of-bounds access, overflow and similar bugs |
| `stress-test.sh --seed 42` | Generate the same tests again |
| `stress-test.sh --time 2` | Set the time limit per test in seconds (default 6) |
| `stress-test.sh --no-gen` | Rerun the inputs already in `tests/input` |
| `stress-test.sh --validator` | Use `anypossible_validator.cpp`, for problems with many valid answers |

Results: `WA` is a wrong answer, `TLE` is over the time limit, `RE` is a crash. The exit code is 0 if all tests passed, 1 if one failed, and 2 if the tests could not run.

`--no-gen` uses the file in `tests/expected_output` if there is one, and runs the brute force otherwise. Generating new tests clears `tests/input` and `tests/expected_output`.

The validator gets the input file and your output file as arguments. It must print `Valid` and exit with 0 to accept. Rewrite it for each problem.

`nogen-stress-test.sh`, `multiple-valid-stress-test.sh` and `nogen-multiple-valid-stress-test.sh` are shortcuts for these options.

## Other scripts

- `scripts/code-migrate.sh`: copies `solution.cpp` to `migrations/codes/<tag>.cpp`, then commits and pushes that file. Line 2 of the solution must be a tag, such as `// tag: leetcode/find_max_path`. Use `--no-push` to only commit.
- `scripts/test-migrate.sh`: saves the current solution, tests and logs in `migrations/stress-tests`. `--clear` deletes the earlier saves first.

## Folders

```
code/         solution, bruteforce, test_gen, checker, anypossible_validator
algo/         debug.hpp, used when AshutoshOS is defined
config/       Sublime build files and snippets
scripts/      the scripts above
tests/        input, expected_output, actual_output, failed
logs/         one log per test
migrations/   saved solutions
```
