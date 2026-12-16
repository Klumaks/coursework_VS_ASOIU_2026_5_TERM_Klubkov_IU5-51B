from pathlib import Path
from assembler import assemble
manual = [int(s,16) for line in Path('firmware/manual.hex').read_text().splitlines()
          if len(s:=line.split()[0])==4]
auto = [int(s,16) for s in Path('build/rotate.hex').read_text().split()[1:]]
assert len(manual)==24 and auto==manual+[0]*40
assert assemble('NOP; test\nNOT R3')==[0x4000,0x9600]
for bad in ['ADD R8,R1','LDI R2,256','JUMP 64','a: a:','BEQ R1,R2,missing',
            'LOAD R0,R1','NOP\n'*65,'HALT R0','a: HALT\na: HALT']:
    try:
        assemble(bad)
    except ValueError:
        continue
    raise AssertionError(bad)
print('PASS: assembler 24 words match, padding and 9 negative cases')
