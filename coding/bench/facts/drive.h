/* drive.h: what the judge of a C program needs; the cases are written by
   judge.pl after it. The same file judges both sides. The program itself is
   in another file, which does not see this one: a helper of it may have the
   name of a function of these headers. */
#include <math.h>
#include <setjmp.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

static jmp_buf fj_back;
static const char *fj_raised;

/* the two functions that judge.pl writes beside the program */
void fj_arm(jmp_buf *back);
const char *fj_told(void);

/* what the model's program calls for an error; the reasoning's goes back by itself. A
   task with no error says nothing of it, and the program may have a fail of its own. */
#ifdef FJ_FAIL
_Noreturn void fail(const char *name) { fj_raised = name; longjmp(fj_back, 1); }
#endif
static void fj_hear(void) { if (!fj_raised) fj_raised = fj_told(); }

static bool fj_same_int(int64_t a, int64_t b) { return a == b; }
static bool fj_same_bool(bool a, bool b) { return a == b; }
static bool fj_same_float(double a, double b) { return fabs(a - b) <= 1e-9 * fmax(1.0, fabs(b)); }
static bool fj_same_string(Str a, Str b)
{
    return a.n == b.n && (a.n == 0 || memcmp(a.c, b.c, (size_t)a.n * sizeof(int32_t)) == 0);
}
#define FJ_LIST(NAME, T, E)                                                  \
    static bool fj_same_##NAME(T a, T b)                                     \
    {                                                                        \
        if (a.n != b.n) return false;                                        \
        for (int64_t i = 0; i < a.n; i++) if (!fj_same_##E(a.v[i], b.v[i])) return false; \
        return true;                                                         \
    }
FJ_LIST(ints, IntList, int)
FJ_LIST(floats, FloatList, float)
FJ_LIST(strings, StrList, string)
FJ_LIST(rows, IntListList, ints)

static void fj_show_int(int64_t v) { printf("%lld", (long long)v); }
static void fj_show_bool(bool v) { fputs(v ? "true" : "false", stdout); }
static void fj_show_float(double v) { printf("%.17g", v); }
static void fj_show_string(Str s)
{
    putchar('"');
    for (int64_t i = 0; i < s.n && i < 300; i++) {
        uint32_t c = (uint32_t)s.c[i];
        if (c == '"' || c == '\\') printf("\\%c", (int)c);
        else if (c < 32 || c == 127) printf("\\u%04x", c);
        else if (c < 128) putchar((int)c);
        else if (c < 0x800) { putchar((int)(0xC0 | c >> 6)); putchar((int)(0x80 | (c & 63))); }
        else if (c < 0x10000) { putchar((int)(0xE0 | c >> 12)); putchar((int)(0x80 | (c >> 6 & 63))); putchar((int)(0x80 | (c & 63))); }
        else { putchar((int)(0xF0 | (c >> 18 & 7))); putchar((int)(0x80 | (c >> 12 & 63))); putchar((int)(0x80 | (c >> 6 & 63))); putchar((int)(0x80 | (c & 63))); }
    }
    putchar('"');
}
#define FJ_SHOW(NAME, T, E)                                                  \
    static void fj_show_##NAME(T a)                                          \
    {                                                                        \
        putchar('[');                                                        \
        for (int64_t i = 0; i < a.n && i < 40; i++) { if (i) fputs(", ", stdout); fj_show_##E(a.v[i]); } \
        putchar(']');                                                        \
    }
FJ_SHOW(ints, IntList, int)
FJ_SHOW(floats, FloatList, float)
FJ_SHOW(strings, StrList, string)
FJ_SHOW(rows, IntListList, ints)

/* Each case is a process of its own, ended after 2 s: one that crashes or does
   not end says nothing of the others. It says itself what it got. A right one ends
   with 42, for a program that calls exit(0) is not right. Before it the same process
   runs the last case that was right, and the case itself once: what the program keeps
   from a call may not change the next one, as in Python and Cocolog, where all cases
   are one process. After five cases that do not end the others are not run. */
static int fj_right, fj_total, fj_said, fj_endless;
static bool (*fj_before)(bool);

static void fj_run(bool (*one)(bool), const char *call)
{
    fj_total++;
    if (fj_endless >= 5) return;
    fflush(stdout);
    pid_t p = fork();
    if (p == 0) {
        alarm(2);
        if (fj_before) { fj_before(false); alarm(2); }
        one(false);
        bool ok = one(fj_said < 5);
        fflush(stdout);
        _exit(ok ? 42 : 1);
    }
    int st = 0;
    if (p < 0 || waitpid(p, &st, 0) < 0) { puts("the judge cannot start a process"); exit(3); }
    if (WIFEXITED(st) && WEXITSTATUS(st) == 42) { fj_right++; fj_before = one; return; }
    if (WIFSIGNALED(st) && WTERMSIG(st) == SIGALRM) fj_endless++;
    if (WIFSIGNALED(st) && fj_said < 5)
        printf("%s, and the program %s\n", call, WTERMSIG(st) == SIGALRM ? "does not end in 2 s" : strsignal(WTERMSIG(st)));
    else if (WIFEXITED(st) && WEXITSTATUS(st) != 1 && fj_said < 5)
        printf("%s, and the program ends the process\n", call);
    fj_said++;
}
