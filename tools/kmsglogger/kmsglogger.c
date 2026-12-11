/* Diagnostic /init wrapper (recovery test builds only).
 * Saves the kernel log to the unused tail of the RECOVERY partition
 * (offset 15 MiB, 1 MiB): once synchronously before starting the real init,
 * then every 0.5 s for 120 s from a child process. */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/klog.h>
#include <sys/stat.h>
#include <sys/sysmacros.h>
#include <unistd.h>

#define LOG_OFF  (15L * 1024 * 1024)
#define LOG_SIZE (1024 * 1024)
static char buf[LOG_SIZE];

static void save(int fd, const char *tag, int i) {
    int hdr = snprintf(buf, 96, "KMSGLOG %s tick=%d\n", tag, i);
    int n = klogctl(3 /* SYSLOG_ACTION_READ_ALL */, buf + hdr, LOG_SIZE - hdr - 1);
    if (n < 0) n = snprintf(buf + hdr, 64, "klogctl failed\n");
    memset(buf + hdr + n, 0, LOG_SIZE - hdr - n);
    pwrite(fd, buf, LOG_SIZE, LOG_OFF);
    fsync(fd);
}

int main(int argc, char **argv) {
    (void)argc;
    if (getenv("KMSGLOGGER_STARTED") == NULL) {
        setenv("KMSGLOGGER_STARTED", "1", 1);
        mknod("/kmsglog.blk", S_IFBLK | 0600, makedev(179, 8)); /* mmcblk0p8 = RECOVERY */
        int fd = -1;
        for (int t = 0; fd < 0 && t < 200; t++) {   /* eMMC is probed asynchronously */
            fd = open("/kmsglog.blk", O_WRONLY);
            if (fd < 0) usleep(100000);
        }
        if (fd >= 0) {
            save(fd, "pre-init", 0);
            if (fork() == 0) {
                for (int i = 1; i < 240; i++) { usleep(500000); save(fd, "running", i); }
                _exit(0);
            }
            close(fd);
        }
    }
    execv("/init.real", argv);
    return 127;
}
