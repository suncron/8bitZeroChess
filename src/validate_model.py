"""Standalone build-side validation of the immutable ZPV1-v7 byte ABI."""
from struct import unpack_from

HEADER = bytes([90,80,86,49,7,8,16,5,149,0,0,4,31,16,8,8])
LUT = bytes.fromhex('fff0e1d3c7bbafa59b91888078716a645e58534e4945403d3935322f2c2a272523201e1d1b19181615141211100f0e0e0d0c0b0b0a090908080707060606050505040404040303030303020202020202020202')


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate(model):
    require(len(model) == 1529 and model[:16] == HEADER, 'Expected 1529-byte ZPV1-v7 model and exact header')
    # Every nibble is a legal index; check all templates, even unused ones.
    require(not any((x >> 1) & x & 0x55 for x in model[408:440]), 'Reserved first-layer ternary code')
    for offset, fmt, limit in ((440,'8b',64), (448,'596b',31), (1044,'<149h',4096),
                               (1358,'8b',64), (1382,'8b',64), (1406,'8b',64), (1430,'8b',64), (1438,'8b',31)):
        require(all(-limit <= x <= limit for x in unpack_from(fmt, model, offset)), f'Out-of-range model field at {offset}')
    for offset in (1342,1366,1390,1414):
        require(not any(model[j] & model[j+1] for j in range(offset, offset+16, 2)), f'Overlapping deep masks at {offset}')
    require(model[1446:] == LUT, 'Incorrect frozen exponential LUT')
