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

typedef struct BankAccount {
    int64_t balance;
} BankAccount;

typedef struct Point {
    int64_t x;
    int64_t y;
} Point;

typedef struct Stack {
    CG_List items;
} Stack;

typedef struct Meter {
    double value;
    const char * label;
} Meter;

typedef struct Switch {
    bool flag;
} Switch;

Counter Counter_new(void) {
    Counter self;
    self.count = INT64_C(0);
    return self;
}

BankAccount BankAccount_new(void) {
    BankAccount self;
    self.balance = INT64_C(0);
    return self;
}

Point Point_new(void) {
    Point self;
    self.x = INT64_C(0);
    self.y = INT64_C(0);
    return self;
}

Stack Stack_new(void) {
    Stack self;
    self.items = cs_lint(0, 0);
    return self;
}

Meter Meter_new(void) {
    Meter self;
    self.value = 0.0;
    self.label = "m";
    return self;
}

Switch Switch_new(void) {
    Switch self;
    self.flag = false;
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

int Counter_apply(Counter *self, int64_t p_step, int64_t *out, const char **error) {
    int64_t f_count = self->count;
    (void)p_step;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    if (!(((p_step) >= (INT64_C(0))))) { *error = "negative_step"; return 0; }
    if (((p_step) > (INT64_C(10)))) {
        f_count = cs_add_i(f_count, INT64_C(10));
    } else {
        f_count = cs_add_i(f_count, p_step);
    }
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

int BankAccount_deposit(BankAccount *self, int64_t p_amount, int64_t *out, const char **error) {
    int64_t f_balance = self->balance;
    (void)p_amount;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    if (!(((p_amount) > (INT64_C(0))))) { *error = "invalid_amount"; return 0; }
    f_balance = cs_add_i(f_balance, p_amount);
    self->balance = f_balance;
    *out = f_balance;
    return 1;
    return 0;
}

int BankAccount_withdraw(BankAccount *self, int64_t p_amount, int64_t *out, const char **error) {
    int64_t f_balance = self->balance;
    (void)p_amount;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    if (!(((p_amount) > (INT64_C(0))))) { *error = "invalid_amount"; return 0; }
    if (!(((f_balance) >= (p_amount)))) { *error = "insufficient_funds"; return 0; }
    f_balance = cs_sub_i(f_balance, p_amount);
    self->balance = f_balance;
    *out = f_balance;
    return 1;
    return 0;
}

int BankAccount_get_balance(BankAccount *self, int64_t *out, const char **error) {
    int64_t f_balance = self->balance;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->balance = f_balance;
    *out = f_balance;
    return 1;
    return 0;
}

int Point_move(Point *self, int64_t p_dx, int64_t p_dy, const char **error) {
    int64_t f_x = self->x;
    int64_t f_y = self->y;
    (void)p_dx;
    (void)p_dy;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_x = cs_add_i(f_x, p_dx);
    f_y = cs_add_i(f_y, p_dy);
    self->x = f_x;
    self->y = f_y;
    return 1;
    return 0;
}

int Point_move_to(Point *self, int64_t p_nx, int64_t p_ny, const char **error) {
    int64_t f_x = self->x;
    int64_t f_y = self->y;
    (void)p_nx;
    (void)p_ny;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_x = p_nx;
    f_y = p_ny;
    self->x = f_x;
    self->y = f_y;
    return 1;
    return 0;
}

int Point_norm1(Point *self, int64_t *out, const char **error) {
    int64_t f_x = self->x;
    int64_t f_y = self->y;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->x = f_x;
    self->y = f_y;
    *out = cs_add_i(cs_abs_i(f_x), cs_abs_i(f_y));
    return 1;
    return 0;
}

int Point_get_x(Point *self, int64_t *out, const char **error) {
    int64_t f_x = self->x;
    int64_t f_y = self->y;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->x = f_x;
    self->y = f_y;
    *out = f_x;
    return 1;
    return 0;
}

int Point_get_y(Point *self, int64_t *out, const char **error) {
    int64_t f_x = self->x;
    int64_t f_y = self->y;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->x = f_x;
    self->y = f_y;
    *out = f_y;
    return 1;
    return 0;
}

int Stack_push(Stack *self, int64_t p_value, int64_t *out, const char **error) {
    CG_List f_items = self->items;
    (void)p_value;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_items = cs_linsert(f_items, cs_llen(f_items), p_value);
    self->items = f_items;
    *out = cs_llen(f_items);
    return 1;
    return 0;
}

int Stack_pop(Stack *self, int64_t *out, const char **error) {
    CG_List f_items = self->items;
    int64_t l_top = 0;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    if (!(((cs_llen(f_items)) > (INT64_C(0))))) { *error = "empty_stack"; return 0; }
    l_top = cs_lget(f_items, cs_sub_i(cs_llen(f_items), INT64_C(1)));
    f_items = cs_lremove(f_items, cs_sub_i(cs_llen(f_items), INT64_C(1)));
    self->items = f_items;
    *out = l_top;
    return 1;
    return 0;
}

int Stack_size(Stack *self, int64_t *out, const char **error) {
    CG_List f_items = self->items;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->items = f_items;
    *out = cs_llen(f_items);
    return 1;
    return 0;
}

int Stack_clear(Stack *self, const char **error) {
    CG_List f_items = self->items;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_items = cs_lint(0, 0);
    self->items = f_items;
    return 1;
}

int Meter_add(Meter *self, double p_delta, double *out, const char **error) {
    double f_value = self->value;
    const char * f_label = self->label;
    (void)p_delta;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_value = cs_f((f_value) + (p_delta));
    self->value = f_value;
    self->label = f_label;
    *out = f_value;
    return 1;
    return 0;
}

int Meter_scale(Meter *self, double p_factor, double *out, const char **error) {
    double f_value = self->value;
    const char * f_label = self->label;
    (void)p_factor;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_value = cs_f((f_value) * (p_factor));
    self->value = f_value;
    self->label = f_label;
    *out = f_value;
    return 1;
    return 0;
}

int Meter_relabel(Meter *self, const char * p_prefix, const char * *out, const char **error) {
    double f_value = self->value;
    const char * f_label = self->label;
    (void)p_prefix;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_label = cs_strcat(p_prefix, f_label);
    self->value = f_value;
    self->label = f_label;
    *out = f_label;
    return 1;
    return 0;
}

int Meter_get_value(Meter *self, double *out, const char **error) {
    double f_value = self->value;
    const char * f_label = self->label;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->value = f_value;
    self->label = f_label;
    *out = f_value;
    return 1;
    return 0;
}

int Meter_get_label(Meter *self, const char * *out, const char **error) {
    double f_value = self->value;
    const char * f_label = self->label;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->value = f_value;
    self->label = f_label;
    *out = f_label;
    return 1;
    return 0;
}

int Switch_flip(Switch *self, bool *out, const char **error) {
    bool f_flag = self->flag;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_flag = (!(f_flag));
    self->flag = f_flag;
    *out = f_flag;
    return 1;
    return 0;
}

int Switch_set(Switch *self, bool p_value, bool *out, const char **error) {
    bool f_flag = self->flag;
    (void)p_value;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    f_flag = p_value;
    self->flag = f_flag;
    *out = f_flag;
    return 1;
    return 0;
}

int Switch_get(Switch *self, bool *out, const char **error) {
    bool f_flag = self->flag;
    (void)out;
    if (setjmp(cs_jmp) != 0) { *error = cs_err; return 0; }
    self->flag = f_flag;
    *out = f_flag;
    return 1;
    return 0;
}

