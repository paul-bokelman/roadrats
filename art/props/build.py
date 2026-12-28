"""Writes out/<prop>.glb. blender -b --factory-startup -P build.py -- [prop or start of a name...]   (nothing: all of them)"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
import jar
PROPS = {'jar_fun_pills': jar.build_jar, 'jar_broken': jar.build_broken}
def pill(i):
    o = part(f'pill_{i+1}', jar.PILLS[i](True), sharp=48); low = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -low))); return o
for i in range(8): PROPS[f'pill_{i+1}'] = lambda i=i: pill(i)
import everyday, off_truck, finds; PROPS.update(everyday.PROPS); PROPS.update(off_truck.PROPS); PROPS.update(finds.PROPS)
A = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for n, f in PROPS.items():
    if A and not any(n.startswith(a) for a in A): continue
    start(); export(n, f())
