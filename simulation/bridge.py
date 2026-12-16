"""Keyboard and display bridge. All five operations execute on the RTL."""
import os, time
name='alu'
from pathlib import Path
import cocotb
from cocotb.triggers import Timer

smoke = int(os.environ.get('SMOKE','0'))

@cocotb.test()
async def interactive(dut):
    import pygame as pg
    pg.display.init()
    pg.font.init()
    screen = pg.display.set_mode((760,430))
    pg.display.set_caption('IU5   /   '+name.upper())
    fonts = {n:pg.font.Font(None,n) for n in (25,34,52,115)}
    mint,white,gray = '#65edc9','#f2f6ff','#abbcd2'
    def label(s,x,y,size=34,color=white):
        screen.blit(fonts[size].render(str(s),True,color),(x,y))
    def val(pin):
        return int(pin.value)
    dut.clk.value=0
    dut.reset.value=1
    dut.request.value=0
    dut.port_a.value=dut.port_b.value=dut.port_c.value=0
    queue=[]
    fields=['','']
    selected=op=0
    result='...'
    waiting=False
    ops='ADD SUB AND OR XOR'.split()
    start=time.monotonic()
    t=0
    while True:
        if t%16==0:
            if smoke:
                if t==64:
                    for k in "37\t15\r":
                        pg.event.post(pg.event.Event(pg.KEYDOWN,scripted=True,key=ord(k),unicode=k))
            for e in pg.event.get():
                if not smoke and (e.type==pg.QUIT or (e.type==pg.KEYDOWN and e.key==pg.K_ESCAPE)):
                    pg.quit()
                    return
                if smoke and not getattr(e,"scripted",False): continue
                if e.type!=pg.KEYDOWN:
                    continue
                if not waiting and not queue:
                    if e.key!=pg.K_TAB: result="..."
                    if e.key in (pg.K_UP,pg.K_DOWN):
                        op=(op+(1 if e.key==pg.K_DOWN else -1))%5
                    elif e.key==pg.K_TAB:
                        selected^=1
                    elif e.key==pg.K_BACKSPACE:
                        fields[selected]=fields[selected][:-1]
                    elif e.unicode and e.unicode in '0123456789' and len(fields[selected])<3:
                        fields[selected]+=e.unicode
                    elif e.key in (pg.K_RETURN,pg.K_KP_ENTER):
                        if all(f and int(f)<=255 for f in fields):
                            queue.append((op+1,*map(int,fields)))
                        else:
                            result='0..255!'
        dut.reset.value=int(t<4)
        dut.request.value=0
        if t>40 and queue and not waiting:
            a,b,c=queue.pop(0)
            dut.port_a.value=a
            dut.port_b.value=b
            dut.port_c.value=c
            dut.request.value=1
            waiting=True
        await Timer(500,units='us')
        dut.clk.value=1
        await Timer(500,units='us')
        dut.clk.value=0
        if val(dut.ack):
            result=str(val(dut.port_d))
            waiting=False
        if t%16==0:
            screen.fill('#101928')
            label('IU5   /   VERILOG SOC                                    '+'ALU SERVICE',36,30,25,mint)
            pg.draw.line(screen,'#354459',(36,70),(720,70))
            for j,s in enumerate(['B','C','D']):
                x=36+j*236
                label(s,x,108,34,mint if j==selected else gray)
                label((fields[j] or '_') if j<2 else result,x,155,52)
            for j,s in enumerate(ops):
                label(s,36+j*140,256,34,mint if j==op else gray)
            label('TAB    B / C        UP / DOWN    Operation        ENTER    Run        ESC    Exit',36,364,25,gray)
            pg.display.flip()
            if smoke and t==416:
                pg.image.save(screen,'build/'+name+'.png')
        t+=1
        if smoke and t>=max(1300,smoke*1000):
            assert result=='52'
            print('BRIDGE OK',name,t,result,flush=True)
            pg.quit()
            return
        if t%4==0:
            time.sleep(max(0,start+t/1000-time.monotonic()))

if __name__=='__main__':
    from cocotb.runner import get_runner
    import xml.etree.ElementTree as ET
    sim=get_runner('icarus')
    sim.build(verilog_sources=[Path(f) for f in ('rtl/soc_top.v','rtl/cpu_core.v')],
              hdl_toplevel='soc_top',parameters={'ROM_FILE':'"build/'+name+'.hex"'},always=True)
    log=sim.test(hdl_toplevel='soc_top',test_module='bridge',test_dir=Path.cwd())
    if not Path(log).exists(): raise SystemExit(1)
    report=ET.parse(log)
    if report.find(".//testcase") is None or report.find(".//failure") is not None or report.find(".//error") is not None:
        raise SystemExit(1)
