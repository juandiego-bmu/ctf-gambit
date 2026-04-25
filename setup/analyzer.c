// gambit-analyze: runs stockfish bench at a given depth and logs the result.
// needs suid so it can write to /var/log/gambit/ from any user.
// usage: gambit-analyze <depth>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "usage: %s <depth>\n", argv[0]);
        return 1;
    }

    // need real root, not just euid, otherwise system() drops privs
    if (setuid(0) != 0 || setgid(0) != 0) {
        perror("setuid");
        return 1;
    }

    // run bench at requested depth, keep last 5 lines
    char cmd[2048];
    snprintf(cmd, sizeof(cmd),
        "echo '--- bench depth=%s ---' >> /var/log/gambit/analysis.log; "
        "/usr/games/stockfish bench 16 1 %s 2>&1 | tail -n 5 "
        ">> /var/log/gambit/analysis.log",
        argv[1], argv[1]);

    system(cmd);
    printf("Analysis appended to /var/log/gambit/analysis.log\n");
    return 0;
}
