import os, sys
sys.path.insert(0, os.getcwd())
from solution import max_of_two
assert max_of_two(2, 3) == 3
assert max_of_two(2, -3) == 2
assert max_of_two(-1, -5) == -1
assert max_of_two(-5, -3) == -3
assert max_of_two(-3, -5) == -3
assert max_of_two(-7, 2) == 2
assert max_of_two(0, -1) == 0
assert max_of_two(7, 7) == 7
