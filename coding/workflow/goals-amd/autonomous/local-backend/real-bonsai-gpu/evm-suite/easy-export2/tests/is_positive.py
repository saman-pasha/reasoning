import os, sys
sys.path.insert(0, os.getcwd())
from solution import is_positive
assert is_positive(2) is True
assert is_positive(0) is False
assert is_positive(-3) is False
assert is_positive(100) is True
