// SJE overrides for functions I couldn't find stubs for,
// as well as ones that I think function sig has changed,
// so we can define wrappers.

#include <tasks.h>

#ifndef CONFIG_INSTALLER
extern struct task* first_task;
int get_task_info_by_id(int unknown_flag, int task_id, void *task_attr)
{
    // task_id is something like two u16s concatenated.  The flag argument,
    // present on most D45 but not on D678 or some later D45 (presumably DryOS version based)
    // allows controlling if the task info request uses the whole thing, or only the low half.
    //
    // ML calls with this set to 1, meaning task_id is used as is,
    // if 0, the high half is masked out first.
    //
    // D678 doesn't have the 1 option, we use the low half as index
    // to find the full value.
    struct task *task = first_task + (task_id & 0xffff);
    return _get_task_info_by_id(task->taskId, task_attr);
}
#endif

#if !defined(CONFIG_INSTALLER) && defined(T7_DIAG)
/* ---- 2000D port diagnostics (opt-in: build with T7_DIAG=1) ----
 * property / GUI-state log (ML/LOGS/PROPS.LOG) and timing probes (ML/LOGS/TIMING.LOG)
 * Property handlers only record into RAM; a separate task writes to the card,
 * so Canon's PropMgr task never waits on file I/O. */
#include <dryos.h>
#include <property.h>
#include <propvalues.h>
#include <lens.h>
#include <fio-ml.h>
#include <timer.h>

#define PLOG_N 64
static struct { int ms; uint32_t prop; uint32_t v0; uint32_t v1; unsigned len; } plog_ring[PLOG_N];
static volatile int plog_head = 0, plog_tail = 0;

static void plog_add(uint32_t prop, uint32_t *buf, unsigned len)
{
    int h = plog_head;
    int next = (h + 1) % PLOG_N;
    if (next == plog_tail) return; /* full: drop */
    plog_ring[h].ms = get_ms_clock();
    plog_ring[h].prop = prop;
    plog_ring[h].v0 = len >= 4 ? buf[0] : (len ? ((uint8_t*)buf)[0] : 0);
    plog_ring[h].v1 = len >= 8 ? buf[1] : 0;
    plog_ring[h].len = len;
    plog_head = next;
}

PROP_HANDLER(PROP_GUI_STATE)   { plog_add(property, buf, len); }
PROP_HANDLER(PROP_ISO)         { plog_add(property, buf, len); }
PROP_HANDLER(PROP_ISO_AUTO)    { plog_add(property, buf, len); }
PROP_HANDLER(PROP_SHUTTER)     { plog_add(property, buf, len); }
PROP_HANDLER(PROP_APERTURE)    { plog_add(property, buf, len); }
PROP_HANDLER(PROP_PIC_QUALITY) { plog_add(property, buf, len); }

static void t7_timing_flush();
static void plog_task()
{
    int lines = 0;
    int last_gs = -1, last_iso = -1, last_mode = -1;
    msleep(3000);
    while (lines < 600)
    {
        char out[1024];
        int n = 0;
        while (plog_tail != plog_head && n < (int)sizeof(out) - 100)
        {
            int t = plog_tail;
            n += snprintf(out + n, sizeof(out) - n, "%08d prop %08x = %x %x (len %d)\n",
                plog_ring[t].ms, (int)plog_ring[t].prop, (int)plog_ring[t].v0, (int)plog_ring[t].v1, plog_ring[t].len);
            plog_tail = (t + 1) % PLOG_N;
            lines++;
        }
        /* also sample ML's view every second, so we see it even if no handler fires */
        int gs = gui_state, iso = lens_info.raw_iso, mode = CURRENT_GUI_MODE;
        if (gs != last_gs || iso != last_iso || mode != last_mode)
        {
            n += snprintf(out + n, sizeof(out) - n, "%08d ML: gui_state=%d gui_mode=%d raw_iso=%d raw_shutter=%d QR=%d PLAY=%d picq=%x\n",
                get_ms_clock(), gs, mode, iso, lens_info.raw_shutter, QR_MODE ? 1 : 0, PLAY_MODE ? 1 : 0, pic_quality);
            last_gs = gs; last_iso = iso; last_mode = mode;
            lines++;
        }
        if (n)
        {
            FILE *f = FIO_CreateFileOrAppend("ML/LOGS/PROPS.LOG");
            if (f) { FIO_WriteFile(f, out, n); FIO_CloseFile(f); }
        }
        t7_timing_flush();
        msleep(1000);
    }
}
TASK_CREATE("plog_task", plog_task, 0, 0x1e, 0x1000);

/* timing probes: collected in RAM (cheap, no card I/O in the measured code),
 * written to ML/LOGS/TIMING.LOG by plog_task once a second */
static char t7_tbuf[2048];
static volatile int t7_tlen = 0;
void t7_diag_log(const char *fmt, int a, int b)
{
    char line[120];
    int n = snprintf(line, sizeof(line), fmt, a, b);
    int old = cli();
    if (t7_tlen + n < (int)sizeof(t7_tbuf)) { memcpy(t7_tbuf + t7_tlen, line, n); t7_tlen += n; }
    sei(old);
}
static void t7_timing_flush()
{
    static char out[2048];
    int old = cli();
    int n = t7_tlen;
    memcpy(out, t7_tbuf, n);
    t7_tlen = 0;
    sei(old);
    if (!n) return;
    FILE *f = FIO_CreateFileOrAppend("ML/LOGS/TIMING.LOG");
    if (f) { FIO_WriteFile(f, out, n); FIO_CloseFile(f); }
}
#endif

#if !defined(CONFIG_INSTALLER) && !defined(T7_DIAG)
/* timing probes compiled in but disabled */
void t7_diag_log(const char *fmt, int a, int b) { }
#endif

#ifndef CONFIG_INSTALLER
/* Expo menu (FEATURE_EXPO_ISO) references bv_auto, which lives with
 * FEATURE_EXPO_OVERRIDE (not enabled on 2000D): expo override stays off. */
int __attribute__((weak)) bv_auto = 0;
#endif
