"""Validate PNG/DMI independently; optionally stage a native BYOND pixel test.
Requires Pillow. Usage: python3 tests/verify_dmi.py export.dmi Model/Base.dmi
"""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import struct
import zlib
from PIL import Image


def read_dmi(path):
    data = Path(path).read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    pos, descriptions, states = 8, [], []
    while pos < len(data):
        size, kind = struct.unpack_from('>I4s', data, pos)
        chunk = data[pos + 8:pos + 8 + size]
        crc = struct.unpack_from('>I', data, pos + 8 + size)[0]
        assert zlib.crc32(kind + chunk) == crc, f'CRC inválido: {kind}'
        if kind == b'zTXt' and chunk.startswith(b'Description\0'):
            assert chunk[12] == 0
            descriptions.append(zlib.decompress(chunk[13:]).decode())
        pos += size + 12
    assert len(descriptions) == 1
    width = height = None
    for line in descriptions[0].splitlines():
        if '=' not in line:
            continue
        key, value = map(str.strip, line.split('=', 1))
        if key == 'state':
            states.append(dict(name=json.loads(value), loop=0, rewind=0, movement=0))
        elif key == 'width':
            width = int(value)
        elif key == 'height':
            height = int(value)
        elif states:
            states[-1][key] = list(map(float, value.split(','))) if key == 'delay' else int(value)
    for state in states:
        state.setdefault('delay', [1.0] * state['frames'])
    return width, height, states


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('export')
    parser.add_argument('reference')
    parser.add_argument('--byond-fixture', type=Path)
    args = parser.parse_args()
    width, height, states = read_dmi(args.export)
    assert (width, height, states) == read_dmi(args.reference), 'Metadados diferentes da referência'
    image = Image.open(args.export).convert('RGBA')
    columns = image.width // width
    assert image.width % width == 0 and image.height % height == 0
    tiles = []
    for state in states:
        for frame in range(1, state['frames'] + 1):
            for direction in [2, 1, 4, 8, 6, 10, 5, 9][:state['dirs']]:
                index = len(tiles)
                x, y = index % columns * width, index // columns * height
                signature = ''
                for dy in range(height):
                    for dx in range(width):
                        pixel = image.getpixel((x + dx, y + dy))
                        signature += ('#' + bytes(pixel).hex() if pixel[3] else '') + ';'
                tiles.append(dict(state=state['name'], movement=state['movement'], frame=frame,
                                  dir=direction, hash=hashlib.md5(signature.encode()).hexdigest()))
    for index in range(len(tiles), columns * (image.height // height)):
        x, y = index % columns * width, index // columns * height
        assert image.crop((x, y, x + width, y + height)).getchannel('A').getbbox() is None
    print(f'OK — CRC/zlib, {len(states)} states, {len(tiles)} tiles, metadados equivalentes à referência')
    if args.byond_fixture:
        assert width == height == 32, 'O teste BYOND deste fixture usa tiles 32×32'
        args.byond_fixture.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(args.export, args.byond_fixture / 'export.dmi')
        shutil.copyfile(Path(__file__).with_name('validate_byond.dm'), args.byond_fixture / 'validate.dm')
        expected = dict(tiles=tiles, all_states=list(dict.fromkeys(s['name'] for s in states)))
        (args.byond_fixture / 'expected.json').write_text(json.dumps(expected))


if __name__ == '__main__':
    main()
