import unittest

from textops import join_words


class JoinWordsTests(unittest.TestCase):
    def test_three_words(self):
        self.assertEqual(join_words(["a", "b", "c"], ", "), "a, b, c")

    def test_single_word(self):
        self.assertEqual(join_words(["x"], "-"), "x")

    def test_empty_list(self):
        self.assertEqual(join_words([], "-"), "")

    def test_empty_word_items(self):
        self.assertEqual(join_words(["", ""], "+"), "+")

    def test_two_words(self):
        self.assertEqual(join_words(["left", "right"], "/"), "left/right")


if __name__ == "__main__":
    unittest.main()
