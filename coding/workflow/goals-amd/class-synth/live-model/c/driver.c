#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include <stdbool.h>

#include "solution.c"



static void scenario_livecounterbasic(void) {
    Counter obj = Counter_new();
    {
        int64_t out;
        const char *err;
        int ok = Counter_value(&obj, &out, &err);
        if (ok) {
            printf("case(1, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(1, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_increment(&obj, INT64_C(3), &out, &err);
        if (ok) {
            printf("case(2, value(%lld))", (long long)out); fputc(10, stdout);
        } else {
            printf("case(2, raised(%s))", err); fputc(10, stdout);
        }
    }
    {
        int64_t out;
        const char *err;
        int ok = Counter_increment(&obj, INT64_C(2), &out, &err);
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

int main(void) {
    scenario_livecounterbasic();
    return 0;
}
