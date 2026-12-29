// SPDX-License-Identifier: Apache-2.0
// wp60-boostd: short memory and CPU boost for the Oukitel WP60 (MT6855).
//  touch:    DRAM 5500, top-app uclamp.min 40, until 1.5 s after the
//            last touch event (MediaTek's framework normally sends such hints).
//  GPU busy: DRAM 5500 while the GPU runs hard, until 3 s after the load ends.
// Screen off: nothing is held, and the GPU is not sampled.
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/system_properties.h>
#include <time.h>
#include <unistd.h>

#define DDR "/sys/devices/platform/soc/1c00f000.dvfsrc/1c00f000.dvfsrc:dvfsrc-helper/dvfsrc_req_ddr_opp"
#define UCLAMP "/dev/cpuctl/top-app/cpu.uclamp.min"
#define GPU_UTIL "/sys/kernel/ged/hal/gpu_utilization"
#define GPU_FREQ "/sys/kernel/ged/hal/current_freqency"
#define TOUCH_NAME "NVTCapacitiveTouchScreen"

enum { DDR_5500 = 0, DDR_3200 = 2, DDR_NONE = 255 };
enum { TOUCH_MS = 1500, SAMPLE_MS = 250, GPU_TAIL_MS = 3000, OFF_MS = 2000 };

static volatile sig_atomic_t quit;
static void on_signal(int s) { (void)s; quit = 1; }

static long long now_ms(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000LL + t.tv_nsec / 1000000;
}
static int get(const char *p, char *b, size_t n) {
    int f = open(p, O_RDONLY | O_CLOEXEC);
    if (f < 0) return -1;
    ssize_t r = read(f, b, n - 1);
    close(f);
    if (r < 0) return -1;
    b[r] = 0;
    return 0;
}
static int put(const char *p, const char *v) {
    int f = open(p, O_WRONLY | O_CLOEXEC);
    if (f < 0) return -1;
    ssize_t r = write(f, v, strlen(v));
    close(f);
    return r < 0 ? -1 : 0;
}
// Set by DisplayPowerController: 2 is Display.STATE_ON. System services may not
// read the backlight (sysfs_leds).
static int screen_on(void) {
    char b[PROP_VALUE_MAX] = "";
    return __system_property_get("debug.tracing.screen_state", b) > 0 && atoi(b) == 2;
}
static int open_touch(void) {
    DIR *d = opendir("/dev/input");
    struct dirent *e;
    int found = -1;
    while (d && found < 0 && (e = readdir(d))) {
        char p[300], name[80] = "";
        if (strncmp(e->d_name, "event", 5)) continue;
        snprintf(p, sizeof p, "/dev/input/%s", e->d_name);
        int f = open(p, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (f < 0) continue;
        if (ioctl(f, EVIOCGNAME(sizeof name - 1), name) >= 0 && !strcmp(name, TOUCH_NAME)) found = f;
        else close(f);
    }
    if (d) closedir(d);
    return found;
}

static int ddr = -1, clamp;
static void set_ddr(int v) {
    char b[8];
    if (v == ddr) return;
    snprintf(b, sizeof b, "%d", v);
    if (!put(DDR, b)) ddr = v;
}
static void set_clamp(int on) {
    char b[32];
    if (on == clamp) return;
    if (get(UCLAMP, b, sizeof b)) return;
    // The power HAL uses the same file for app launches: leave its value alone.
    if (on && atof(b) == 0 && strncmp(b, "max", 3)) { if (put(UCLAMP, "40")) return; }
    if (!on && atof(b) == 40) put(UCLAMP, "0");
    clamp = on;
}

int main(int argc, char **argv) {
    int verbose = 0, touch_ddr = DDR_5500, o;
    while ((o = getopt(argc, argv, "vd:")) != -1) {
        if (o == 'v') verbose = 1;
        else if (o == 'd') touch_ddr = atoi(optarg);  // DRAM level for touch, 2 = 3200
        else return 2;
    }
    struct sigaction sa = {.sa_handler = on_signal};
    sigaction(SIGTERM, &sa, NULL);
    sigaction(SIGINT, &sa, NULL);
    sigaction(SIGHUP, &sa, NULL);
    setvbuf(stdout, NULL, _IOLBF, 0);

    int tfd = open_touch();
    if (tfd < 0) { fprintf(stderr, "touch screen not found\n"); return 1; }
    set_ddr(DDR_NONE);

    long long touch_until = 0, gpu_until = 0, next = 0;
    int busy = 0, lit = 0, shown = -1;
    while (!quit) {
        long long t = now_ms();
        if (t >= next) {
            char b[64];
            lit = screen_on();
            if (lit) {
                int util = 0, idx = 0, khz = 0;
                if (!get(GPU_UTIL, b, sizeof b)) util = atoi(b);
                if (!get(GPU_FREQ, b, sizeof b)) sscanf(b, "%d %d", &idx, &khz);
                busy = util >= 80 && khz >= 800000 ? busy + 1 : 0;
                if (busy >= 2) gpu_until = t + GPU_TAIL_MS;
            } else {
                busy = 0;
                touch_until = gpu_until = 0;
            }
            next = t + (lit ? SAMPLE_MS : OFF_MS);
        }
        int touch = t < touch_until, gpu = t < gpu_until;
        set_ddr(gpu ? DDR_5500 : touch ? touch_ddr : DDR_NONE);
        set_clamp(touch);
        if (verbose && shown != (touch | gpu << 1)) {
            shown = touch | gpu << 1;
            printf("%lld touch=%d gpu=%d\n", (long long)time(NULL), touch, gpu);
        }
        struct pollfd p = {.fd = tfd, .events = POLLIN};
        long long wait = next - now_ms();
        if (poll(&p, 1, wait > 0 ? (int)wait : 0) > 0) {
            struct input_event ev[64];
            ssize_t r = read(tfd, ev, sizeof ev);
            if (r < 0 && errno != EAGAIN && errno != EINTR) break;
            // Screen off, or just waking up: look again before boosting.
            if (!lit) { usleep(50000); next = 0; continue; }
            touch_until = now_ms() + TOUCH_MS;
            // Busy touch streams (120 Hz+) need no more than one pass per 20 ms.
            set_ddr(now_ms() < gpu_until ? DDR_5500 : touch_ddr);
            set_clamp(1);
            usleep(20000);
        }
    }
    set_ddr(DDR_NONE);
    set_clamp(0);
    return 0;
}
