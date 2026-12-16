`timescale 1ns/1ps
// IF uses a speculative sequential address. EX redirects on a taken branch.
module Program_Counter(input clk, reset, redirect, advance,
    input [5:0] target, output reg [5:0] pc);
    always @(posedge clk)
        if (reset) pc <= 0;
        else if (redirect) pc <= target;
        else if (advance) pc <= pc + 1'b1;
endmodule

module Register_File(input clk, reset, we, input [2:0] ra, rb,
    input [7:0] wd, output [7:0] a,b);
    reg [7:0] r[0:7];
    integer i;
    assign a = r[ra];
    assign b = r[rb];
    always @(posedge clk)
        if (reset) for(i=0;i<8;i=i+1) r[i] <= 0;
        else if (we && ra!=0) r[ra] <= wd;
endmodule

module ALU(input [3:0] op,input [7:0] a,b, output reg [7:0] y);
    always @* case(op)
        4: y=a+b;
        5: y=a-b;
        6: y=a&b;
        7: y=a|b;
        8: y=a^b;
        9: y=~a;
        default: y=0;
    endcase
endmodule

// RUN/HALT state and qualified side effects. An invalid EX slot is a bubble.
module Control_Unit(input clk, reset, valid, eq, lt, input [3:0] op,
    output reg halted, output redirect, wr, store, rd, stop);
    wire active = valid && !halted && !reset;
    assign stop = active && (op==0 || op>=13);
    assign redirect = active && (op==10 || (op==11 && eq) || (op==12 && lt));
    assign wr = active && (op==1 || op==2 || (op>=4 && op<=9));
    assign store = active && op==3;
    assign rd = active && op==2;
    always @(posedge clk)
        if(reset) halted<=0;
        else if(stop) halted<=1;
endmodule

module cpu_core(input clk,reset,hit,input [15:0] instruction,
    input [7:0] data_in, output [5:0] pc,output [7:0] data_addr,data_out,
    output data_we,rd,halted);
    reg valid;
    reg [15:0] ir;
    reg [5:0] ex_pc;
    wire [3:0] op=ir[15:12];
    wire [7:0] a,b,y;
    wire redirect,wr,stop;
    wire accept=hit && !redirect && !stop && !halted;
    wire [7:0] wb=op==1 ? ir[7:0] : op==2 ? data_in : y;
    Program_Counter counter(clk,reset,redirect,accept,ir[5:0],pc);
    Control_Unit control(clk,reset,valid,a==b,a<b,op,halted,redirect,
                         wr,data_we,rd,stop);
    Register_File regs(clk,reset,wr,ir[11:9],ir[8:6],wb,a,b);
    ALU alu(op,a,b,y);
    assign data_addr=b;
    assign data_out=a;
    // Register reads occur in EX, after the previous EX write edge.
    always @(posedge clk) begin
        valid <= !reset && accept;
        if(reset) begin ir<=0; ex_pc<=0; end
        else if(accept) begin ir<=instruction; ex_pc<=pc; end
    end
endmodule
