import os, sys
sys.path.insert(0, os.getcwd())
from solution import is_even
assert is_even(2) is True
assert is_even(3) is False
assert is_even(0) is True
assert is_even(-4) is True
assert is_even(-5) is False
