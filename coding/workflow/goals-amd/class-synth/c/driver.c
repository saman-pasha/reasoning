#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include <stdbool.h>

#include "solution.c"

static void cs_drv_double(double x) {
    char buf[64];
    snprintf(buf, sizeof(buf), "%.17g", x);
    if (!strchr(buf, 46) && !strchr(buf, 101) && !strchr(buf, 69)) strcat(buf, ".0");
    fputs(buf, stdout);
}
static void cs_drv_quote(const char *s) {
    fputc(34, stdout);
    for (; *s; s++) {
        unsigned char c = (unsigned char)*s;
        if (c == 34 || c == 92) { fputc(92, stdout); fputc(c, stdout); }
        else if (c == 10) { fputc(92, stdout); fputc(110, stdout); }
        else if (c == 9) { fputc(92, stdout); fputc(116, stdout); }
        else if (c == 13) { fputc(92, stdout); fputc(114, stdout); }
        else if (c < 32 || c == 127) { fputc(92, stdout); fputc(120, stdout); printf("%02X", (unsigned)c); fputc(92, stdout); }
        else fputc(c, stdout);
    }
    fputc(34, stdout);
}


static void scenario_counterbasic(void) {
    Counter obj = Counter_new();
    {
        int64_t out;
        const char *err;
        int ok = Counter_increment(&obj, INT64_C(3), &out, &err);
        if (ok) {
            printf("case(1, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(1, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_increment(&obj, INT64_C(2), &out, &err);
        if (ok) {
            printf("case(2, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(2, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_value(&obj, &out, &err);
        if (ok) {
            printf("case(3, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(3, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_increment(&obj, (-INT64_C(1)), &out, &err);
        if (ok) {
            printf("case(4, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(4, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_value(&obj, &out, &err);
        if (ok) {
            printf("case(5, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(5, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *err;
        int ok = Counter_reset(&obj, &err);
        if (ok) {
            printf("case(6, value(none))"); fputc(10, stdout);
        } else {
            printf("case(6, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_value(&obj, &out, &err);
        if (ok) {
            printf("case(7, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(7, raised(%s))", err); fputc(10, stdout);
        }
    }
}

static void scenario_counterapply(void) {
    Counter obj = Counter_new();
    {
        int64_t out;
        const char *err;
        int ok = Counter_apply(&obj, INT64_C(20), &out, &err);
        if (ok) {
            printf("case(8, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(8, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_apply(&obj, INT64_C(3), &out, &err);
        if (ok) {
            printf("case(9, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(9, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_apply(&obj, (-INT64_C(1)), &out, &err);
        if (ok) {
            printf("case(10, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(10, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_value(&obj, &out, &err);
        if (ok) {
            printf("case(11, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(11, raised(%s))", err); fputc(10, stdout);
        }
    }
}

static void scenario_bankaccount(void) {
    BankAccount obj = BankAccount_new();
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_get_balance(&obj, &out, &err);
        if (ok) {
            printf("case(12, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(12, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_deposit(&obj, INT64_C(100), &out, &err);
        if (ok) {
            printf("case(13, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(13, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_deposit(&obj, INT64_C(50), &out, &err);
        if (ok) {
            printf("case(14, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(14, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_deposit(&obj, (-INT64_C(5)), &out, &err);
        if (ok) {
            printf("case(15, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(15, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_deposit(&obj, INT64_C(0), &out, &err);
        if (ok) {
            printf("case(16, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(16, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_withdraw(&obj, INT64_C(40), &out, &err);
        if (ok) {
            printf("case(17, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(17, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_withdraw(&obj, INT64_C(1000), &out, &err);
        if (ok) {
            printf("case(18, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(18, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_withdraw(&obj, (-INT64_C(1)), &out, &err);
        if (ok) {
            printf("case(19, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(19, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_get_balance(&obj, &out, &err);
        if (ok) {
            printf("case(20, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(20, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = BankAccount_withdraw(&obj, INT64_C(110), &out, &err);
        if (ok) {
            printf("case(21, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(21, raised(%s))", err); fputc(10, stdout);
        }
    }
}

static void scenario_pointmoves(void) {
    Point obj = Point_new();
    {
        int64_t out;
        const char *err;
        int ok = Point_norm1(&obj, &out, &err);
        if (ok) {
            printf("case(22, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(22, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *err;
        int ok = Point_move(&obj, INT64_C(3), (-INT64_C(4)), &err);
        if (ok) {
            printf("case(23, value(none))"); fputc(10, stdout);
        } else {
            printf("case(23, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Point_get_x(&obj, &out, &err);
        if (ok) {
            printf("case(24, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(24, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Point_get_y(&obj, &out, &err);
        if (ok) {
            printf("case(25, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(25, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Point_norm1(&obj, &out, &err);
        if (ok) {
            printf("case(26, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(26, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *err;
        int ok = Point_move_to(&obj, (-INT64_C(2)), INT64_C(5), &err);
        if (ok) {
            printf("case(27, value(none))"); fputc(10, stdout);
        } else {
            printf("case(27, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Point_norm1(&obj, &out, &err);
        if (ok) {
            printf("case(28, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(28, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *err;
        int ok = Point_move(&obj, INT64_C(0), INT64_C(0), &err);
        if (ok) {
            printf("case(29, value(none))"); fputc(10, stdout);
        } else {
            printf("case(29, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Point_get_x(&obj, &out, &err);
        if (ok) {
            printf("case(30, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(30, raised(%s))", err); fputc(10, stdout);
        }
    }
}

static void scenario_stackops(void) {
    Stack obj = Stack_new();
    {
        int64_t out;
        const char *err;
        int ok = Stack_size(&obj, &out, &err);
        if (ok) {
            printf("case(31, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(31, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_pop(&obj, &out, &err);
        if (ok) {
            printf("case(32, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(32, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_push(&obj, INT64_C(10), &out, &err);
        if (ok) {
            printf("case(33, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(33, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_push(&obj, INT64_C(20), &out, &err);
        if (ok) {
            printf("case(34, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(34, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_size(&obj, &out, &err);
        if (ok) {
            printf("case(35, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(35, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_pop(&obj, &out, &err);
        if (ok) {
            printf("case(36, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(36, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_pop(&obj, &out, &err);
        if (ok) {
            printf("case(37, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(37, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_pop(&obj, &out, &err);
        if (ok) {
            printf("case(38, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(38, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_size(&obj, &out, &err);
        if (ok) {
            printf("case(39, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(39, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_push(&obj, INT64_C(7), &out, &err);
        if (ok) {
            printf("case(40, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(40, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *err;
        int ok = Stack_clear(&obj, &err);
        if (ok) {
            printf("case(41, value(none))"); fputc(10, stdout);
        } else {
            printf("case(41, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Stack_size(&obj, &out, &err);
        if (ok) {
            printf("case(42, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(42, raised(%s))", err); fputc(10, stdout);
        }
    }
}

static void scenario_meterops(void) {
    Meter obj = Meter_new();
    {
        double out;
        const char *err;
        int ok = Meter_get_value(&obj, &out, &err);
        if (ok) {
            printf("case(43, value(");
            cs_drv_double(out);
            printf("))"); fputc(10, stdout);
        } else {
            printf("case(43, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *out;
        const char *err;
        int ok = Meter_get_label(&obj, &out, &err);
        if (ok) {
            printf("case(44, value(");
            cs_drv_quote(out);
            printf("))"); fputc(10, stdout);
        } else {
            printf("case(44, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        double out;
        const char *err;
        int ok = Meter_add(&obj, 2.5, &out, &err);
        if (ok) {
            printf("case(45, value(");
            cs_drv_double(out);
            printf("))"); fputc(10, stdout);
        } else {
            printf("case(45, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        double out;
        const char *err;
        int ok = Meter_add(&obj, 1.25, &out, &err);
        if (ok) {
            printf("case(46, value(");
            cs_drv_double(out);
            printf("))"); fputc(10, stdout);
        } else {
            printf("case(46, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        double out;
        const char *err;
        int ok = Meter_scale(&obj, 2.0, &out, &err);
        if (ok) {
            printf("case(47, value(");
            cs_drv_double(out);
            printf("))"); fputc(10, stdout);
        } else {
            printf("case(47, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *out;
        const char *err;
        int ok = Meter_relabel(&obj, "k", &out, &err);
        if (ok) {
            printf("case(48, value(");
            cs_drv_quote(out);
            printf("))"); fputc(10, stdout);
        } else {
            printf("case(48, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *out;
        const char *err;
        int ok = Meter_relabel(&obj, "c", &out, &err);
        if (ok) {
            printf("case(49, value(");
            cs_drv_quote(out);
            printf("))"); fputc(10, stdout);
        } else {
            printf("case(49, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        const char *out;
        const char *err;
        int ok = Meter_get_label(&obj, &out, &err);
        if (ok) {
            printf("case(50, value(");
            cs_drv_quote(out);
            printf("))"); fputc(10, stdout);
        } else {
            printf("case(50, raised(%s))", err); fputc(10, stdout);
        }
    }
}

static void scenario_switchops(void) {
    Switch obj = Switch_new();
    {
        bool out;
        const char *err;
        int ok = Switch_get(&obj, &out, &err);
        if (ok) {
            printf("case(51, value(%s))", out ? "true" : "false"); fputc(10, stdout);
        } else {
            printf("case(51, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        bool out;
        const char *err;
        int ok = Switch_flip(&obj, &out, &err);
        if (ok) {
            printf("case(52, value(%s))", out ? "true" : "false"); fputc(10, stdout);
        } else {
            printf("case(52, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        bool out;
        const char *err;
        int ok = Switch_flip(&obj, &out, &err);
        if (ok) {
            printf("case(53, value(%s))", out ? "true" : "false"); fputc(10, stdout);
        } else {
            printf("case(53, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        bool out;
        const char *err;
        int ok = Switch_set(&obj, true, &out, &err);
        if (ok) {
            printf("case(54, value(%s))", out ? "true" : "false"); fputc(10, stdout);
        } else {
            printf("case(54, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        bool out;
        const char *err;
        int ok = Switch_get(&obj, &out, &err);
        if (ok) {
            printf("case(55, value(%s))", out ? "true" : "false"); fputc(10, stdout);
        } else {
            printf("case(55, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        bool out;
        const char *err;
        int ok = Switch_set(&obj, false, &out, &err);
        if (ok) {
            printf("case(56, value(%s))", out ? "true" : "false"); fputc(10, stdout);
        } else {
            printf("case(56, raised(%s))", err); fputc(10, stdout);
        }
    }
}

int main(void) {
    scenario_counterbasic();
    scenario_counterapply();
    scenario_bankaccount();
    scenario_pointmoves();
    scenario_stackops();
    scenario_meterops();
    scenario_switchops();
    return 0;
}
