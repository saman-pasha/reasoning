import os, sys
sys.path.insert(0, os.getcwd())
from solution import double
assert double(2) == 4
assert double(-3) == -6
assert double(0) == 0
assert double(123456) == 246912
