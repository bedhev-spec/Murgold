"""Check the order of the files: each one uses only files above it in the TOC, and the specs load them in the same order."""

from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / 'Murgold'
# Uses of a later file, on purpose: only while drawing, or at a click.
LATER = {('Forever', 'Skin'), ('Modern', 'Skin'), ('Result', 'open')}
SPEC_LISTS = 4  # window_support, bar, gold and murgold: each names the files it loads

lines = (ADDON / 'Murgold.toc').read_text(encoding='utf-8').splitlines()
order = [line.strip().removesuffix('.lua') for line in lines if line.strip() and not line.startswith('#')]
place = {name: index for index, name in enumerate(order)}

# Comments and texts are not code.
NOISE = re.compile(r'--\[\[.*?\]\]|--[^\n]*|"(?:\\.|[^"\\\n])*"', re.S)
code = {name: NOISE.sub('', (ADDON / f'{name}.lua').read_text(encoding='utf-8')) for name in order}
home = {part: name for name in order for part in re.findall(r'(?:^|\n)\s*(?:function )?ns\.(\w+)\s*[=(]', code[name])}

used = set()
for name in order:
    assert len(re.findall(r'\bns\b(?!\.)', code[name])) <= 1, f'{name}.lua uses ns without a name after it: this check cannot follow it'
    for part in set(re.findall(r'\bns\.(\w+)', code[name])):
        assert part in home, f'{name}.lua uses ns.{part}, which no file makes'
        if place[home[part]] > place[name]:
            used.add((name, part))
assert used == LATER, f'Uses of a later file that are not agreed: {sorted(used - LATER)}; agreed but gone: {sorted(LATER - used)}'

found = 0
for path in sorted((ROOT / 'tests').glob('*.lua')):
    for listed in re.findall(r'ipairs\(\{([^{}]*)\}\)\s*do\s+assert\(loadfile\(', path.read_text(encoding='utf-8')):
        names = re.findall(r'"(\w+)"', listed)
        found += 1
        assert names == sorted(names, key=place.__getitem__), f'{path.name} loads the files in another order than the TOC'
        if path.name == 'window_support.lua':
            missing = set(order) - set(names) - {'Launcher'}  # murgold_spec loads that one
            assert not missing, f'{path.name} does not load {sorted(missing)}'
assert found == SPEC_LISTS, f'{found} lists of files in the specs instead of {SPEC_LISTS}'

print(f'Order of {len(order)} files: ok')
