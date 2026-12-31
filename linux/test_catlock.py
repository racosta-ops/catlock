import unittest

from catlock import DoubleEsc, is_target


def toggles(*events):
    d = DoubleEsc()
    return sum(d.feed(*e) for e in events)


class Test(unittest.TestCase):
    def test_double_tap(self):
        self.assertEqual(toggles((1, 1, 0), (1, 0, .05), (1, 1, .2), (1, 0, .25)), 1)

    def test_too_slow(self):
        self.assertEqual(toggles((1, 1, 0), (1, 0, .05), (1, 1, .9), (1, 0, .95)), 0)

    def test_key_between(self):
        self.assertEqual(toggles((1, 1, 0), (1, 0, .05), (30, 1, .1), (30, 0, .15),
                                 (1, 1, .2), (1, 0, .25)), 0)

    def test_held_esc(self):
        self.assertEqual(toggles((1, 1, 0), (1, 2, .3), (1, 2, .35), (1, 0, .4)), 0)

    def test_other_key_held(self):
        self.assertEqual(toggles((30, 1, 0), (1, 1, .1), (1, 0, .15),
                                 (1, 1, .2), (1, 0, .25)), 0)

    def test_lock_then_unlock(self):
        self.assertEqual(toggles((1, 1, 0), (1, 0, .05), (1, 1, .2), (1, 0, .25),
                                 (1, 1, 2), (1, 0, 2.05), (1, 1, 2.2), (1, 0, 2.25)), 2)

    def test_default_target(self):
        self.assertTrue(is_target("Any keyboard", [1, 28, 30]))
        self.assertFalse(is_target("Mouse", [272, 273]))


if __name__ == "__main__":
    unittest.main()
