"""Import this first: the painter itself has moved on to tools/art, where the game's art is made."""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).parents[1] / "art"))
