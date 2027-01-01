"""Check the order of the files: each one uses only files above it in the TOC, and the specs load them in the same order.
Check the languages: each text of the code is in every table, with the same values."""

from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / 'Murgold'
# Uses of a later file, on purpose: only while drawing, at a click, or at an error.
LATER = {('Guard', 'Read'), ('Forever', 'Skin'), ('Modern', 'Skin'), ('Result', 'open'), ('SettingsPage', 'Launcher')}
SPEC_LISTS = 4  # window_support, bar, gold and murgold: each names the files it loads

lines = (ADDON / 'Murgold.toc').read_text(encoding='utf-8').splitlines()
order = [line.strip().removesuffix('.lua') for line in lines if line.strip() and not line.startswith('#')]
place = {name: index for index, name in enumerate(order)}

# Comments and texts are not code.
NOISE = re.compile(r'--\[\[.*?\]\]|--[^\n]*|"(?:\\.|[^"\\\n])*"', re.S)
code = {name: NOISE.sub('', (ADDON / f'{name}.lua').read_text(encoding='utf-8')) for name in order}
home = {part: name for name in order for part in re.findall(r'(?:^|\n)\s*(?:function ns\.(?=\w+\()|ns\.(?=\w+ =))(\w+)', code[name])}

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
            missing = set(order) - set(names)
            assert not missing, f'{path.name} does not load {sorted(missing)}'
assert found == SPEC_LISTS, f'{found} lists of files in the specs instead of {SPEC_LISTS}'

print(f'Order of {len(order)} files: ok')

# The game may hide these answers: each one is read through Read.plain, on the spot.
HIDDEN = '''GetMoney GetNumGroupMembers UnitGUID UnitIsDeadOrGhost GetUnitName UnitLevel UnitName UnitOnTaxi UnitClassification UnitIsUnit UnitIsGameObject UnitChannelInfo
    GetRepairAllCost InRepairMode GetNumLootItems GetLootSlotLink GetLootSlotType GetLootRollItemLink IsFishingLoot GetRealZoneText GetPlayerTradeMoney GetTargetTradeMoney
    C_Map.GetBestMapForUnit C_Container.CalculateTotalNumberOfFreeBagSlots C_Container.GetContainerNumFreeSlots C_Container.GetContainerItemID C_CVar.GetCVar
    C_Item.GetItemSpell C_Item.GetItemCount C_SpellBook.IsSpellKnown C_InputInterfaceStyle.GetCurrentStyle'''.split()
bare = re.compile(r'(?<!plain\()(?<!plain\(\()(?<!plain\(select\(2, )(?<!plain\(\(select\(2, )(?<![\w.])(?:' + '|'.join(map(re.escape, HIDDEN)) + r')\(')
for name in order:
    found_bare = bare.findall(code[name])
    assert not found_bare, f'{name}.lua reads without Read.plain: {found_bare}'

# A click goes through Controls.click, which refuses the second one of a double click on something else. Only the cross of the search field sets its own: nothing but that field is below.
clicks = sorted(name for name in order if 'Script("OnClick"' in (ADDON / f'{name}.lua').read_text(encoding='utf-8'))
assert clicks == ['Controls', 'Search'], f'OnClick without Controls.click: {clicks}'

# What the game calls is given as ns.guard(...): an error there is told once. Only Guard.lua tells the game of an error.
CALLED = re.compile(r'\b(?:SetScript|HookScript|hooksecurefunc|C_Timer\.(?:NewTicker|After))\(')
def last(source, at):  # the last argument of the call whose bracket opens just before at
    depth, begin = 1, at
    while depth:
        sign = source[at]
        if sign in '"\'': at = source.index(sign, at + 1)
        depth += (sign in '([{') - (sign in ')]}')
        if sign == ',' and depth == 1: begin = at + 1
        at += 1
    return source[begin:at - 1].strip()
for name in order:
    source = re.sub(r'--[^\n]*', '', (ADDON / f'{name}.lua').read_text(encoding='utf-8'))
    for call in CALLED.finditer(source):
        given = last(source, call.end())
        assert given == 'nil' or given.startswith('ns.guard(') and given.endswith(')'), f'{name}.lua gives the game a function without ns.guard: {source[call.start():call.start() + 90]!r}'
    assert not re.search(r'\b(?:RunNextFrame|RegisterCallback|RegisterFrameEventAndCallback|RegisterEventCallback|RegisterUnitEventCallback|ContinueOnAddOnLoaded|ChatFrame_AddMessageEventFilter|AddTooltipPostCall|NewTimer)\b|function SlashCmdList|\bC_Timer\.\w+\b(?!\()', source), f'{name}.lua gives the game a function in a way that this test does not know: guard it, then add it here'
    assert all(given.startswith('ns.guard(') for given in re.split(r'\bSlashCmdList\b[^=~\n]*=(?!=)\s*', source)[1:]), f'{name}.lua has a command without ns.guard'
    assert name == 'Guard' or not re.search(r'\b(?:xpcall|CallErrorHandler|geterrorhandler)\b', code[name]), f'{name}.lua tells the game of an error itself: use ns.try'

# The picture of the farm bar that presents the pause: it cannot reach a farm, a button or the real bar, and no file knows it.
source = re.sub(r'--[^\n]*', '', (ADDON / 'PauseDemo.lua').read_text(encoding='utf-8'))
assert set(re.findall(r'\bRecorder\.(\w+)', source)) == {'current'}, 'PauseDemo.lua does more than ask whether a farm is recorded'
assert set(re.findall(r'\bMurgoldDB\.(\w+)', source)) == {'miniSeen', 'pauseSeen'}, 'PauseDemo.lua reads or writes other saved data'
assert re.findall(r'\bMurgoldDB\.\w+ = [^\n]*', source) == ['MurgoldDB.pauseSeen = true '], 'PauseDemo.lua saves something else'
# Its two check boxes stand on the panel of the text, never on the picture, and change these two settings only.
options = re.findall(r'\boption\((.*)\)', source)
assert [re.findall(r'"(\w+)"', one)[-1] for one in options] == ['noAutoStart', 'autoStop'], 'PauseDemo.lua has other options'
assert re.findall(r'Prompt\.option\((\w+)', source) == ['words'] * 2, 'an option of PauseDemo.lua is not on the panel of the text'
assert not re.search(r'\bMurgoldDB(?!\.\w)', source), 'PauseDemo.lua reaches other saved data'
for word in ('ns.Bar', 'ns.MiniBar', 'ns.Slot', 'ns.Controls', '"Button"', 'SlashCmdList'):
    assert word not in source, f'PauseDemo.lua uses {word}'
known = [name for name in order if name != 'PauseDemo' and 'PauseDemo' in code[name]]
assert not known, f'{known} know the picture of PauseDemo.lua'

# The texts: L("English", ...) and P(count, "one", "several", ...).
TEXT = re.compile(r'"((?:\\.|[^"\\\n])*)"')
LANGUAGES = ('LocaleFr', 'LocaleDe')
# French on purpose: saved words, the letters of the search and of the fonts.
FRENCH = {'Text', 'Offers', 'Skin'}


def arguments(source, at):
    """The arguments of the call whose bracket opens just before at."""
    found, start, depth = [], at, 0
    while True:
        text = TEXT.match(source, at)
        if text:
            at = text.end()
            continue
        sign = source[at]
        if sign in '({[':
            depth += 1
        elif sign in ')}]' and depth:
            depth -= 1
        elif sign == ')' or sign == ',' and not depth:
            found.append(source[start:at])
            start = at + 1
            if sign == ')':
                return found
        at += 1


texts = set()
for name in order:
    if name.startswith('Locale'):
        continue
    source = '\n'.join(re.sub(r'^((?:"(?:\\.|[^"\\])*"|[^"])*?)--.*', r'\1', line) for line in (ADDON / f'{name}.lua').read_text(encoding='utf-8').splitlines())
    for call in re.finditer(r'\b([LP])\(', source):
        given = arguments(source, call.end())
        keys = [text for part in (given[:1] if call[1] == 'L' else given[1:3]) for text in TEXT.findall(part)]
        assert keys, f'{name}.lua: a text that this check cannot read: {call[0]}{", ".join(given)})'
        texts.update(keys)
    if name not in FRENCH:
        for text in TEXT.findall(source):
            assert not re.search('[À-ÖØ-öø-ÿŒœ]', text), f'{name}.lua: not in English: {text}'
for name in LANGUAGES:
    lines = (ADDON / f'{name}.lua').read_text(encoding='utf-8').splitlines()
    pairs = [re.fullmatch(r'    \["(.*)"\] = "(.*)",', line) for line in lines if line.startswith('    [')]
    assert all(pairs), f'{name}.lua: one text on each line'
    table = {pair[1]: pair[2] for pair in pairs}
    assert len(table) == len(pairs), f'{name}.lua has a text twice'
    assert set(table) == texts, f'{name}.lua: missing {sorted(texts - set(table))}; not used {sorted(set(table) - texts)}'
    for key, text in table.items():
        assert sorted(re.findall(r'%\d', key)) == sorted(re.findall(r'%\d', text)), f'{name}.lua: other values: {text}'

# The client draws these at login, or they can stay blank.
drawn = re.search(r'\nlocal LETTERS = "(.*)"\n', (ADDON / 'Skin.lua').read_text(encoding='utf-8'))[1]
for name in LANGUAGES:
    blank = {letter for letter in (ADDON / f'{name}.lua').read_text(encoding='utf-8') if ord(letter) > 127} - set(drawn)
    assert not blank, f'{name}.lua: not in LETTERS of Skin.lua: {sorted(blank)}'

print(f'{len(texts)} texts in {len(LANGUAGES) + 1} languages: ok')
