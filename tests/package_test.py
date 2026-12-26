"""Verify both release archive inventories, contents and version field."""

from pathlib import Path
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
assert '## Interface: 16001' in source_toc
assert '## Title: Murgold' in source_toc
assert '## SavedVariables: MurgoldDB' in source_toc
assert r'## IconTexture: Interface\AddOns\Murgold\Media\Icon' in source_toc
assert expected['Murgold/LICENSE'] == (ROOT / 'LICENSE').read_bytes()

# The client only draws an uncompressed 32-bit texture whose sides are powers of two.
for name in ('Icon', 'Minimap'):
    head = expected[f'Murgold/Media/{name}.tga']
    sides = int.from_bytes(head[12:14], 'little'), int.from_bytes(head[14:16], 'little')
    assert head[2] == 2 and head[16] == 32 and all(side and side & (side - 1) == 0 for side in sides), name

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

    invalid = subprocess.run([*command, 'v1.0.0-rc.0', '--output', output], capture_output=True)
    assert invalid.returncode != 0
print(f'Murgold RC and production ZIPs: {len(expected)} exact entries each')
