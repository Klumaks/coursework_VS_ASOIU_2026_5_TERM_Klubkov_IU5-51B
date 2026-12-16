`timescale 1ns/1ps
module check_tb;
    reg clk=0, reset=1,request=0;
    reg [7:0] op=0,b=0,c=0;
    wire ack;
    wire [7:0] result;
    integer i,j,hits=0,misses=0;
    always #5 clk=~clk;
    soc_top #("build/alu.hex") alu(.clk(clk),.reset(reset),.request(request),
        .port_a(op),.port_b(b),.port_c(c),.ack(ack),.port_d(result));
    reg [7:0] expected;
    always @(posedge clk) if(!reset) begin
        if(alu.hit) hits=hits+1; else misses=misses+1;
    end
    initial begin
        #2000000; $fatal(1,"timeout");
    end
    initial begin
        $dumpfile("build/io.vcd"); $dumpvars(1,check_tb);
        repeat(3) @(negedge clk); reset=0;
        for(i=1;i<=5;i=i+1) for(j=0;j<20;j=j+1) begin
            op=i;b=249+j;c=11*j+13;
            case(i)
                1: expected=b+c;
                2: expected=b-c;
                3: expected=b&c;
                4: expected=b|c;
                5: expected=b^c;
            endcase
            request=1; @(negedge clk); request=0;
            while(ack!==1) @(negedge clk);
            if(result!==expected) $fatal(1,"op %d",op);
        end
        if(!hits || !misses) $fatal(1,"cache");
        $display("PASS: 100 ALU requests, cache hits=%0d misses=%0d",hits,misses);
        $finish;
    end
endmodule
