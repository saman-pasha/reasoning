int printf(const char *, ...);
typedef struct T { int a; } T;
int main(void) { T t = { 3 }; printf("%d\n", t.a); return 0; }
