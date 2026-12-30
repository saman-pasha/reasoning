#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>
#include <math.h>
#include <setjmp.h>
#include <string.h>

#define CS_LIST_MAX 256
typedef struct { int64_t len; int64_t a[CS_LIST_MAX]; } CG_List;

static jmp_buf cs_jmp;
static const char *cs_err;

static _Noreturn void cs_raise(const char *k) {
    cs_err = k;
    longjmp(cs_jmp, 1);
}

static inline __attribute__((unused)) int64_t cs_add_i(int64_t a, int64_t b) {
    int64_t r;
    if (__builtin_add_overflow(a, b, &r)) cs_raise("int_overflow");
    return r;
}
static inline __attribute__((unused)) int64_t cs_sub_i(int64_t a, int64_t b) {
    int64_t r;
    if (__builtin_sub_overflow(a, b, &r)) cs_raise("int_overflow");
    return r;
}
static inline __attribute__((unused)) int64_t cs_mul_i(int64_t a, int64_t b) {
    int64_t r;
    if (__builtin_mul_overflow(a, b, &r)) cs_raise("int_overflow");
    return r;
}
static inline __attribute__((unused)) int64_t cs_neg_i(int64_t a) {
    if (a == INT64_MIN) cs_raise("int_overflow");
    return -a;
}
static inline __attribute__((unused)) int64_t cs_abs_i(int64_t a) {
    if (a == INT64_MIN) cs_raise("int_overflow");
    return a < 0 ? -a : a;
}
static inline __attribute__((unused)) double cs_f(double x) {
    if (!isfinite(x)) cs_raise("float_overflow");
    return x;
}
static inline __attribute__((unused)) double cs_div_f(double a, double b) {
    if (b == 0.0) cs_raise("zero_division");
    return cs_f(a / b);
}
static inline __attribute__((unused)) int64_t cs_quot_i(int64_t a, int64_t b) {
    if (b == 0) cs_raise("zero_division");
    if (a == INT64_MIN && b == -1) cs_raise("int_overflow");
    return a / b;
}
static inline __attribute__((unused)) int64_t cs_rem_i(int64_t a, int64_t b) {
    if (b == 0) cs_raise("zero_division");
    if (a == INT64_MIN && b == -1) return 0;
    return a % b;
}
static inline __attribute__((unused)) int64_t cs_trunc(double x) {
    if (x < -9223372036854775808.0 || x >= 9223372036854775808.0)
        cs_raise("int_overflow");
    return (int64_t)x;
}
static inline __attribute__((unused)) int64_t cs_strlen(const char *s) {
    size_t n = strlen(s), i, c = 0;
    for (i = 0; i < n; i++)
        if ((((unsigned char)s[i]) & 0xC0) != 0x80) c++;
    return (int64_t)c;
}
static inline __attribute__((unused)) int cs_streq(const char *a, const char *b) { return strcmp(a, b) == 0; }
static inline __attribute__((unused)) int cs_strcmp(const char *a, const char *b) { return strcmp(a, b); }
static unsigned char cs_arena[1 << 20];
static size_t cs_arena_used = 0;
static inline __attribute__((unused)) const char *cs_strcat(const char *a, const char *b) {
    size_t la = strlen(a), lb = strlen(b);
    if (cs_arena_used + la + lb + 1 > sizeof(cs_arena)) cs_raise("out_of_memory");
    char *r = (char *)(cs_arena + cs_arena_used);
    memcpy(r, a, la);
    memcpy(r + la, b, lb);
    r[la + lb] = 0;
    cs_arena_used += la + lb + 1;
    return r;
}
static inline __attribute__((unused)) CG_List cs_lint(int64_t n, const int64_t *items) {
    CG_List r;
    r.len = 0;
    if (n < 0 || n > CS_LIST_MAX) cs_raise("list_overflow");
    r.len = n;
    for (int64_t i = 0; i < n; i++) r.a[i] = items ? items[i] : 0;
    return r;
}
static inline __attribute__((unused)) int64_t cs_llen(CG_List l) { return l.len; }
static inline __attribute__((unused)) int64_t cs_lget(CG_List l, int64_t i) {
    if (i < 0 || i >= l.len) cs_raise("index_error");
    return l.a[i];
}
static inline __attribute__((unused)) CG_List cs_lset(CG_List l, int64_t i, int64_t v) {
    if (i < 0 || i >= l.len) cs_raise("index_error");
    l.a[i] = v;
    return l;
}
static inline __attribute__((unused)) CG_List cs_linsert(CG_List l, int64_t i, int64_t v) {
    if (i < 0 || i > l.len || l.len + 1 > CS_LIST_MAX) cs_raise("index_error");
    CG_List r;
    r.len = l.len + 1;
    for (int64_t k = 0; k < i; k++) r.a[k] = l.a[k];
    r.a[i] = v;
    for (int64_t k = i; k < l.len; k++) r.a[k + 1] = l.a[k];
    return r;
}
static inline __attribute__((unused)) CG_List cs_lremove(CG_List l, int64_t i) {
    if (i < 0 || i >= l.len) cs_raise("index_error");
    CG_List r;
    r.len = l.len - 1;
    for (int64_t k = 0; k < i; k++) r.a[k] = l.a[k];
    for (int64_t k = i + 1; k < l.len; k++) r.a[k - 1] = l.a[k];
    return r;
}
static inline __attribute__((unused)) CG_List cs_lsublist(CG_List l, int64_t i, int64_t j) {
    if (i < 0 || j < i || j > l.len) cs_raise("index_error");
    CG_List r;
    r.len = j - i;
    for (int64_t k = 0; k < r.len; k++) r.a[k] = l.a[i + k];
    return r;
}
static inline __attribute__((unused)) CG_List cs_lconcat(CG_List a, CG_List b) {
    if (a.len + b.len > CS_LIST_MAX) cs_raise("list_overflow");
    CG_List r;
    r.len = a.len + b.len;
    for (int64_t k = 0; k < a.len; k++) r.a[k] = a.a[k];
    for (int64_t k = 0; k < b.len; k++) r.a[a.len + k] = b.a[k];
    return r;
}
static inline __attribute__((unused)) int cs_leq(CG_List a, CG_List b) {
    if (a.len != b.len) return 0;
    for (int64_t k = 0; k < a.len; k++)
        if (a.a[k] != b.a[k]) return 0;
    return 1;
}


typedef struct Counter {
    int64_t count;
} Counter;

Counter Counter_new(void) {
    Counter self;
    self.count = INT64_C(0);
    return self;
}

int Counter_increment(Counter *self, int64_t p_step, int64_t *out, const char **error) {
    int64_t f_count = self->count;
    (void)p_step;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    if (!(((p_step) >= (INT64_C(0))))) { *error = "negative_step"; return 0; }
    f_count = cs_add_i(f_count, p_step);
    self->count = f_count;
    *out = f_count;
    return 1;
    return 0;
}

int Counter_reset(Counter *self, const char **error) {
    int64_t f_count = self->count;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_count = INT64_C(0);
    self->count = f_count;
    return 1;
    return 0;
}

int Counter_value(Counter *self, int64_t *out, const char **error) {
    int64_t f_count = self->count;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->count = f_count;
    *out = f_count;
    return 1;
    return 0;
}

