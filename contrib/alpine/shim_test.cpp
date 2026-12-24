#include "musl_compat.hpp"
#include <cassert>
#include <string>
#include <vector>
#include <unistd.h>
int main()
{
    // ground truth from the plain calls
    std::vector<std::string> expected;
    setgrent();
    while (auto* g = getgrent()) expected.push_back(g->gr_name);
    endgrent();
    // start with a 1 byte buffer, grow on ERANGE: no entry may be skipped or repeated
    std::vector<std::string> got;
    std::vector<char> buf(1);
    struct group grp {}; struct group* res = nullptr;
    setgrent();
    for (;;)
    {
        int rc = getgrent_r(&grp, buf.data(), buf.size(), &res);
        if (rc == ERANGE) { buf.resize(buf.size() + 1); continue; }
        if (!res) { assert(rc == ENOENT); break; }
        got.push_back(res->gr_name);
        buf.assign(1, 0);
    }
    endgrent();
    assert(got == expected);
    struct passwd pw {}; struct passwd* pres = nullptr; char big[4096];
    FILE* f = fopen("/etc/passwd", "r");
    assert(fgetpwent_r(f, &pw, big, sizeof big, &pres) == 0 && std::string(pres->pw_name) == "root");
    std::printf("ok groups=%zu\n", got.size());
}
