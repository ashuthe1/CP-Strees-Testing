#include <bits/stdc++.h>
using namespace std;

// Usage: ./test_gen <num_tests> <seed>
// Writes tests/input/test_<i>.txt. The same seed always gives the same tests.

// Keep these small: failing cases stay readable and the bruteforce stays fast.
const int maxN = 6, maxM = 6;
const int maxVal = 20;

// Test cases per file, printed as the first line.
// Set to 0 if the problem has no test case count: prints one case and no count.
const int testCases = 1;

mt19937_64 rng;

// Random integer in [lo, hi]
long long rnd(long long lo, long long hi) {
    return uniform_int_distribution<long long>(lo, hi)(rng);
}

// Edit this function for each problem. It makes one test case, without the count.
string generate_test() {
    int n = rnd(1, maxN);
    int m = rnd(1, maxM);
    stringstream ss;
    ss << n << " " << m << "\n";
    for(int i = 0; i < n; i++) ss << rnd(1, maxVal) << " \n"[i == n-1];
    for(int i = 0; i < m; i++) ss << rnd(1, maxVal) << " \n"[i == m-1];
    return ss.str();
}

int main(int argc, char* argv[]) {
    int num_tests = argc > 1 ? stoi(argv[1]) : 10;
    unsigned long long seed = argc > 2 ? stoull(argv[2]) : random_device{}();
    rng.seed(seed);

    for (int i = 0; i < num_tests; i++) {
        ofstream outfile("../tests/input/test_" + to_string(i) + ".txt");
        if (testCases > 0) outfile << testCases << "\n";
        for (int t = 0; t < max(testCases, 1); t++) outfile << generate_test();
        if (!outfile) {
            cerr << "Failed to write test " << i << "\n";
            return 1;
        }
    }
    return 0;
}
