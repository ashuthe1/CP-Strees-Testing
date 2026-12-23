#include <bits/stdc++.h>
using namespace std;

// Compares two outputs line by line, ignoring whitespace at the ends of lines
// and blank lines at the end of the file.
// Exit code: 0 = match, 1 = mismatch, 2 = could not compare

string trim(const string &str) {
    size_t first = str.find_first_not_of(" \n\r\t");
    if (first == string::npos) return "";
    size_t last = str.find_last_not_of(" \n\r\t");
    return str.substr(first, last - first + 1);
}

vector<string> read_lines(const string &path) {
    ifstream file(path);
    if (!file.is_open()) {
        cerr << "Failed to open file: " << path << endl;
        exit(2);
    }
    vector<string> lines;
    string line;
    while (getline(file, line)) lines.push_back(trim(line));
    while (!lines.empty() && lines.back().empty()) lines.pop_back();
    return lines;
}

int main(int argc, char* argv[]) {
    if (argc < 3) {
        cerr << "Usage: ./checker <actual_output> <expected_output>\n";
        return 2;
    }

    vector<string> actual = read_lines(argv[1]), expected = read_lines(argv[2]);
    int mismatches = 0;

    for (size_t i = 0; i < max(actual.size(), expected.size()); i++) {
        string exp = i < expected.size() ? expected[i] : "<no more output>";
        string act = i < actual.size() ? actual[i] : "<no more output>";
        if (i < actual.size() && i < expected.size() && act == exp) continue;

        if (++mismatches > 10) {
            cout << "(more mismatches not shown)\n";
            break;
        }
        cout << "Mismatch at line " << i + 1 << ":\n";
        cout << "Expected: " << exp << "\n";
        cout << "Actual:   " << act << "\n";
    }

    cout << (mismatches ? "Mismatch\n" : "Match\n");
    return mismatches ? 1 : 0;
}
