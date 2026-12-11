# py pack.py -> out/pets_packed.txt : one compact line block per pet for the Studio builder
# Format per pet:  #Name|K=hex,K=hex...|glowK,glowK
#                  key sx sy sz px py pz [xx xy xz yx yy yz zx zy zz]   (studs; rotation only when not the default)
import json, glob, os
STD = [-1, 0, 0, 0, 0, 1, 0, 1, 0]
def f(v): 
    s = ('%.3f' % v).rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s
out = []
names = [os.path.basename(p)[:-3] for p in sorted(glob.glob('defs/*.py'))]
for n in names:
    J = json.load(open(f'out/{n}/{n.lower()}.json', encoding='utf8'))
    out.append('#%s|%s|%s' % (J['name'], ','.join('%s=%s' % kv for kv in J['colors'].items()), ','.join(J['glow'])))
    for b in J['boxes']:
        k, vals = b[1], b[2:17]
        rot = vals[6:15]
        line = [k] + [f(v) for v in vals[:6]]
        if any(abs(a - c) > 1e-3 for a, c in zip(rot, STD)):
            line += [f(v) for v in rot]
        if len(b) > 17:
            line.append(b[17])
        out.append(' '.join(line))
open('out/pets_packed.txt', 'w', encoding='utf8').write('\n'.join(out) + '\n')
print(len(names), 'pets', sum(len(l) + 1 for l in out), 'chars')
