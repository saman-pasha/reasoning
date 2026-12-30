import unittest

from winstats import running_max


class RunningMaxTests(unittest.TestCase):
    def test_basic(self):
        self.assertEqual(running_max([3, 1, 4, 1, 5]), [3, 3, 4, 4, 5])

    def test_singleton(self):
        self.assertEqual(running_max([7]), [7])

    def test_duplicates(self):
        self.assertEqual(running_max([2, 2, 1]), [2, 2, 2])

    def test_empty(self):
        self.assertEqual(running_max([]), [])

    def test_all_negative(self):
        self.assertEqual(running_max([-2, -5]), [-2, -2])

    def test_mixed_negative_and_zero(self):
        self.assertEqual(running_max([-3, -1, -4, 0, -2]), [-3, -1, -1, 0, 0])


if __name__ == "__main__":
    unittest.main()
