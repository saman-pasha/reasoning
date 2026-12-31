import os, sys
sys.path.insert(0, os.getcwd())
from solution import absolute
assert absolute(0) == 0
assert absolute(5) == 5
assert absolute(-5) == 5
assert absolute(-123) == 123
