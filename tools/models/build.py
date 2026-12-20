"""Run with `python3 tools/models/build.py` to rebuild the editable GLBs."""

from pathlib import Path

from bees import player, enemy
from beetles import beetle, satanbug
from guardians import dragonfly, spider
from luna import queen_luna


def build():
    output = Path(__file__).resolve().parents[2] / "models"
    output.mkdir(exist_ok=True)
    for filename, model in [
        ("player_bee", player()),
        ("yellow_bee", enemy(False)),
        ("red_bee", enemy(True)),
        ("small_beetle", beetle(False)),
        ("large_beetle", beetle(True)),
        ("satanbug", satanbug()),
        ("queen_luna", queen_luna()),
        ("skimmer", dragonfly(False)),
        ("prismwing", dragonfly(True)),
        ("spinner", spider(False)),
        ("thorn_weaver", spider(True)),
    ]:
        model.write(output / (filename + ".glb"))


if __name__ == "__main__":
    build()
