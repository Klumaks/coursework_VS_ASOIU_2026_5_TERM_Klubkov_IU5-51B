`timescale 1ns/1ps
// Inject a tiny program into ROM to test hazards and forbidden writes.
module isa_tb;
    reg clk=0, reset=1;
    wire halted;
    always #5 clk=~clk;
    soc_top dut(.clk(clk),.reset(reset),.halted(halted),
                .request(1'b0));
    initial begin
        #1;
        dut.fetch.rom[0]=16'h10FF; // LDI R0,255 (ignored)
        dut.fetch.rom[1]=16'h1255; // LDI R1,85
        dut.fetch.rom[2]=16'h9200; // NOT R1
        dut.fetch.rom[3]=16'hA005; // skip STORE
        dut.fetch.rom[4]=16'h3200;
        dut.fetch.rom[5]=16'h0000;
        dut.ram[0]=8'h33;
        repeat(2) @(negedge clk); reset=0;
        repeat(24) @(negedge clk);
        if(halted!==1 || dut.core.regs.r[0]!==0 ||
           dut.core.regs.r[1]!==8'hAA || dut.ram[0]!==8'h33)
            $fatal(1,"RAW, R0, flush, HALT");
        $display("PASS: NOT, R0, dependency, jump flush and HALT");
        $finish;
    end
endmodule
