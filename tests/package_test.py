"""Verify both release archive inventories, contents and version field."""

from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / 'Murgold'
TOC = 'Murgold/Murgold.toc'
expected = {path.relative_to(ROOT).as_posix(): path.read_bytes()
            for path in ADDON.rglob('*') if path.is_file()}
source_toc = expected[TOC].decode('utf-8').splitlines()
version_header = next(line for line in source_toc if line.startswith('## Version:'))
assert '## Interface: 16001, 16002' in source_toc
assert '## Title: Murgold' in source_toc
assert '## SavedVariables: MurgoldDB' in source_toc
assert r'## IconTexture: Interface\AddOns\Murgold\Media\Icon' in source_toc
assert expected['Murgold/LICENSE'] == (ROOT / 'LICENSE').read_bytes()

# The client only draws an uncompressed 32-bit texture whose sides are powers of two.
for name in (path for path in expected if path.endswith('.tga')):
    head = expected[name]
    sides = int.from_bytes(head[12:14], 'little'), int.from_bytes(head[14:16], 'little')
    assert head[2] == 2 and head[16] == 32 and all(side and side & (side - 1) == 0 for side in sides), name

# The minimap button has a picture of its own: at 30 px, a smaller copy of the logo looks like the icons of the other addons.
icon, button = expected['Murgold/Media/Icon.tga'], expected['Murgold/Media/Minimap.tga']
for data, side in ((icon, 256), (button, 64)):  # 32-bit, bottom row first
    assert data[0] == 0 and data[12:18] == side.to_bytes(2, 'little') * 2 + bytes((32, 8)), side
gap = sum(abs(button[18 + (y * 64 + x) * 4 + c]
              - sum(icon[18 + ((y * 4 + j) * 256 + x * 4 + i) * 4 + c] for j in range(4) for i in range(4)) / 16)
          for y in range(64) for x in range(64) for c in range(4)) / (64 * 64 * 4)
assert gap > 30, f'Minimap.tga is the logo made smaller: {gap:.1f}'

# A font goes with its license.
for name in (path for path in expected if path.endswith('.ttf')):
    assert b'SIL Open Font License' in expected[f"{name.split('-')[0]}-LICENSE.txt"], name
# Every file is used, and these are the ones that theme_spec sees asked for.
stems = {Path(path).stem for path in expected if path.startswith('Murgold/Media/')} - {'Gelasio-LICENSE', 'NotoSans-LICENSE'}
assert stems == {'Gelasio-Regular', 'NotoSans-Regular', 'NotoSans-SemiBold', 'Fade', 'Glyphs', 'Halo', 'Spark', 'Sheen', 'Icon', 'Minimap', 'Medal', 'LedgerCase', 'LedgerDialogFill',
                 'LedgerFlatEdge', 'LedgerFlatFill', 'LedgerRim', 'LedgerRimThin'}

command = [sys.executable, str(ROOT / 'tools/package.py')]
with TemporaryDirectory(prefix='murgold-package-') as output:
    for tag in ('v1.0.0-rc.1', 'v1.0.0'):
        subprocess.run([*command, tag, '--output', output], check=True, capture_output=True)
        version = tag.removeprefix('v')
        with ZipFile(Path(output) / f'Murgold-{version}.zip') as package:
            names = package.namelist()
            assert len(names) == len(expected) and set(names) == set(expected)
            for name, data in expected.items():
                if name == TOC:
                    lines = [f'## Version: {version}' if line == version_header else line
                             for line in source_toc]
                    data = ('\n'.join(lines) + '\n').encode('utf-8')
                assert package.read(name) == data, name

    for tag in ('v1.0.0-rc.0', '1.0.0', 'v1.0'):
        invalid = subprocess.run([*command, tag, '--output', output], capture_output=True)
        assert invalid.returncode != 0 and b'Expected vMAJOR' in invalid.stderr, tag

    # What package.py must refuse, each in a fresh copy of the addon.
    toc = source_toc + ['']
    for case, name, text in (('Unexpected file', 'Stray.lua', ''),
                             ('Unsupported addon media', 'Media/Stray.png', ''),
                             ('Duplicate addon file', 'Murgold.toc', '\n'.join(toc + ['Run.lua'])),
                             ('exactly one Version', 'Murgold.toc', '\n'.join([version_header] + toc)),
                             ('Invalid TOC entry', 'Murgold.toc', '\n'.join(toc + ['Sub/Run.lua'])),
                             ('Expected regular file', 'Murgold.toc', '\n'.join(toc + ['Missing.lua']))):
        copy = Path(output) / 'copy'
        shutil.copytree(ADDON, copy / 'Murgold')
        shutil.copytree(ROOT / 'tools', copy / 'tools')
        (copy / 'Murgold' / name).write_text(text, encoding='utf-8')
        refused = subprocess.run([sys.executable, str(copy / 'tools/package.py'), 'v1.0.0'],
                                 capture_output=True, text=True)
        assert refused.returncode != 0 and case in refused.stderr, case
        shutil.rmtree(copy)
print(f'Murgold RC and production ZIPs: {len(expected)} exact entries each')
