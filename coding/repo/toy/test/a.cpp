extern "C" int printf(const char *, ...);
namespace n { int t = 4; int f(int x) { return x + t; } }
int main() { int k = 2; printf("%d\n", n::f(k)); return 0; }
