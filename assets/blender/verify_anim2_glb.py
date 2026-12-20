import json
import struct
from pathlib import Path


def read_glb(path):
    data = Path(path).read_bytes()
    json_len = struct.unpack_from('<I', data, 12)[0]
    doc = json.loads(data[20:20 + json_len])
    bin_start = 20 + json_len + 8
    blob = data[bin_start:]

    def values(accessor_index):
        acc = doc['accessors'][accessor_index]
        view = doc['bufferViews'][acc['bufferView']]
        offset = view.get('byteOffset', 0) + acc.get('byteOffset', 0)
        component = {5126: 'f', 5123: 'H', 5125: 'I'}[acc['componentType']]
        width = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[acc['type']]
        stride = view.get('byteStride', struct.calcsize(component) * width)
        out = []
        for i in range(acc['count']):
            pos = offset + i * stride
            out.append(struct.unpack_from('<' + component * width, blob, pos))
        return out

    result = {}
    for animation in doc.get('animations', []):
        channels = []
        for channel in animation['channels']:
            sampler = animation['samplers'][channel['sampler']]
            times = values(sampler['input'])
            outputs = values(sampler['output'])
            node = doc['nodes'][channel['target']['node']].get('name', '?')
            channels.append((node, channel['target']['path'], times, outputs))
        result[animation['name']] = channels
    return result


def at(ch, seconds):
    node, path, times, outputs = ch
    i = min(range(len(times)), key=lambda n: abs(times[n][0] - seconds))
    return node, path, times[i][0], outputs[i]


def span(ch):
    values = ch[3]
    return max(max(v) - min(v) for v in zip(*values))


for path in ('models/king.glb', 'models/pawn.glb'):
    animations = read_glb(path)
    print(path)
    for name, channels in animations.items():
        duration = max(c[2][-1][0] for c in channels)
        print(' ', name, 'duration=%.3f' % duration,
              'channels=%d' % len(channels),
              'max_sampler_span=%.3f' % max(span(c) for c in channels))
        if name in ('Checkmated', 'Promote'):
            for seconds in (0.0, duration / 2.0, duration):
                interesting = [c for c in channels if c[0] in ('Root', 'Body', 'Head', 'Sword', 'Arm.L', 'Arm.R')]
                sample = [at(c, seconds)[3] for c in interesting if c[1] in ('translation', 'rotation')]
                print('   t=%.3f first_samples=%s' % (seconds, [[round(x, 3) for x in v] for v in sample[:6]]))
