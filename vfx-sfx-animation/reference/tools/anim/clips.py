"""Every Elementborn R15 clip: importing this registers them all in lib.CLIPS (build.py solves and checks them).
Sets: c_shared (blocks, reactions, movement), c_brawler, c_jian (Iron Jian), c_sling (Slingshot), c_elements
(each element's M1 strike chain), c_powers (Tide, Stone, Flame, Gust, Ice: Z X C V F)."""
import c_brawler  # noqa: F401

# Known residuals allowed past the default limits, per clip, with the reason.
ALLOW = {}
