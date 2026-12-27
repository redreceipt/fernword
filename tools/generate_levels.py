#!/usr/bin/env python3
"""Generate Fernword/Resources/levels.json from SCOWL word lists.

Usage: generate_levels.py <scowl>/final Fernword/Resources/levels.json
Deterministic: the same lists always give the same levels.
"""
import json
import random
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

LEVELS = 1000
ATTEMPTS = 60
MAX_SIDE = 11

# Kept out of puzzles and bonus words. Stems match any word that starts with them.
BLOCKED = set("""
anal anus arse arses ass asses boob boobs bra bras bong bongs booze boozed boozer boozes boozy butt butts
cock cocks coon coons crap craps cum cums damn damned damns dago dagos dick dicks dike dikes dong dongs dyke dykes
fag fags feces gook gooks gyp gyps hell heroin hooker hookers horny ho hos hoe hoes incest jap japs jism kike kikes
knob knobs lesbo lust lusts lusty mick micks nude nudes nudity opium orgy orgies pee peed pees pimp pimps piss
poo pot pothead prick pricks pube pubes pubic queer queers rectum scrotum semen sex sexed sexes sexy sexier sexist
sexual slag slags slave slaves smut snot spic spics stoned strip stripper suicide teat teats testes tit tits tramp
turd turds urine vagina vulva wench weed weeds wog wogs wop wops screw screwed screws hump humped humps
kill killed killer killers kills murder murders gun guns drunk drunks beer beers wine wines rum rums gin gins ale ales
vodka lager lagers cocaine dope doped dopes drug drugs drugged cigar cigars tobacco
abusing abuse abused abuses diked enema enemas killing lethal mucking poof poofs puss racism racist racists gob gobs
""".split())
# Real words, but no fun to be required to find. They still count as bonus words.
AWKWARD = set("""
ifs hes shes ohs ups ins pas pis mas dos wot wive ohm ode cox mien bani pap noes geed teed geld char cur
ashcan cuing genii infix pended tripos albeit ceded kidded seeps poops ridding ruing
""".split())
BLOCKED_STEMS = tuple("""
bastard bitch bugger bollock bullshit chink cunt dildo ejacul erect erotic faggot fuck genital goddam hooker
lesbian masturb molest negro nigg nipple orgasm penis pervert piss porn prostitut rape rapi raping rapist retard
shit slut sodom spastic stripp testic tranny twat wank whor
""".split())


def load(folder, sizes):
    words = set()
    for size in sizes:
        for region in ("english", "american"):
            path = folder / f"{region}-words.{size}"
            if path.exists():
                words |= set(path.read_text(encoding="latin-1").split())
    return {
        w for w in words
        if re.fullmatch(r"[a-z]{3,7}", w)
        and re.search(r"[aeiouy]", w)
        and w not in BLOCKED
        and not w.startswith(BLOCKED_STEMS)
    }


def is_inflection(word, words):
    """Plain plurals and -ed forms make dull wheels."""
    return (word.endswith("s") and word[:-1] in words) or (word.endswith("ed") and (word[:-2] in words or word[:-1] in words))


def shape(number):
    """(wheel size, most words in the crossword) for a zero-based level number."""
    if number < 3:
        return 3, 3
    if number < 12:
        return 4, 4 + number // 6
    if number < 80:
        return 5, 6 + number // 40
    if number < 300:
        return 6, 8 + number // 150
    return (7 if number % 2 else 6), 10 + min(number // 400, 2)


def fits(grid, word, x, y, down):
    dx, dy = (0, 1) if down else (1, 0)
    if (x - dx, y - dy) in grid or (x + dx * len(word), y + dy * len(word)) in grid:
        return 0
    crossings = 0
    for i, letter in enumerate(word):
        cell = (x + dx * i, y + dy * i)
        if cell in grid:
            # Two filled cells in a row would swallow a word already lying this way.
            if grid[cell] != letter or (cell[0] - dx, cell[1] - dy) in grid:
                return 0
            crossings += 1
        elif (cell[0] + dy, cell[1] + dx) in grid or (cell[0] - dy, cell[1] - dx) in grid:
            return 0
    return crossings


def bounds(cells):
    xs, ys = [c[0] for c in cells], [c[1] for c in cells]
    return min(xs), min(ys), max(xs) - min(xs) + 1, max(ys) - min(ys) + 1


def layout(words, limit, rng):
    """Interlock up to `limit` words; the first is always included."""
    best, best_score = None, None
    for _ in range(ATTEMPTS):
        rest = words[1:]
        rng.shuffle(rest)
        rest.sort(key=len, reverse=rng.random() < 0.7)
        down = rng.random() < 0.5
        placed = [(words[0], 0, 0, down)]
        grid = {((0, i) if down else (i, 0)): c for i, c in enumerate(words[0])}
        for word in rest:
            if len(placed) == limit:
                break
            options = []
            for (cx, cy), letter in grid.items():
                for i, c in enumerate(word):
                    if c != letter:
                        continue
                    for d in (False, True):
                        x, y = (cx, cy - i) if d else (cx - i, cy)
                        crossings = fits(grid, word, x, y, d)
                        if not crossings:
                            continue
                        cells = [(x, y + k) if d else (x + k, y) for k in range(len(word))]
                        _, _, w, h = bounds(list(grid) + cells)
                        if max(w, h) <= MAX_SIDE:
                            options.append((-crossings, w * h + abs(w - h), rng.random(), x, y, d))
            if options:
                _, _, _, x, y, d = min(options)
                placed.append((word, x, y, d))
                for k, c in enumerate(word):
                    grid[(x, y + k) if d else (x + k, y)] = c
        _, _, w, h = bounds(grid)
        score = (len(placed), -(w * h + 2 * abs(w - h)))
        if best_score is None or score > best_score:
            best, best_score = (placed, grid), score
    placed, grid = best
    left, top, _, _ = bounds(grid)
    return [(word, x - left, y - top, d) for word, x, y, d in placed]


def main():
    source, target = Path(sys.argv[1]), Path(sys.argv[2])
    rng = random.Random(14)
    easy = load(source, (10, 20))
    common = easy | load(source, (35,))
    known = common | load(source, (40, 50, 55, 60, 70))

    def spelled_from(base, words):
        have = Counter(base)
        return sorted(w for w in words if not Counter(w) - have)

    bases = defaultdict(list)
    for word in sorted(easy):
        if word not in AWKWARD and not is_inflection(word, common):
            bases[len(word)].append(word)
    for pool in bases.values():
        rng.shuffle(pool)

    levels, wheels, recent = [], set(), []
    while len(levels) < LEVELS:
        number = len(levels)
        size, limit = shape(number)
        if not bases[size]:
            sys.exit(f"ran out of {size}-letter words at level {number + 1}")
        base = bases[size].pop()
        wheel = "".join(sorted(base))
        if wheel in wheels:
            continue
        # Early levels stick to the most familiar words.
        pool = spelled_from(base, easy if number < 80 else common)
        pool = [w for w in pool if w != base and w not in AWKWARD]
        rng.shuffle(pool)
        # Prefer words not used in the last few levels and skip dull plurals.
        pool.sort(key=lambda w: (w in recent, is_inflection(w, common), w not in easy))
        need = max(2, limit - 3)
        placed = layout([base] + pool[: limit * 2], limit, rng)
        if len(placed) < need:
            continue
        wheels.add(wheel)
        used = {w for w, *_ in placed}
        recent = (recent + sorted(used))[-60:]
        letters = list(base)
        while "".join(letters) == base:
            rng.shuffle(letters)
        levels.append({
            "letters": "".join(letters).upper(),
            "words": [{"text": w.upper(), "x": x, "y": y, "down": d} for w, x, y, d in placed],
            "bonus": [w.upper() for w in spelled_from(base, known) if w not in used],
        })

    lines = ",\n".join(json.dumps(level, separators=(",", ":")) for level in levels)
    target.write_text(f"[\n{lines}\n]\n")


if __name__ == "__main__":
    main()
