`timescale 1ns/1ps
// Four direct-mapped lines. Fill on a miss, retry IF next cycle.
module Memory_Top #(parameter ROM_FILE="firmware/rotate.hex")
    (input clk,reset,input [5:0] pc,output hit,output [15:0] instruction);
    reg [15:0] rom[0:63], line[0:3];
    reg [3:0] tag[0:3];
    reg [3:0] present;
    wire [1:0] idx=pc[1:0];
    initial begin
        $readmemh(ROM_FILE,rom);
    end
    assign hit=present[idx] && tag[idx]==pc[5:2];
    assign instruction=line[idx];
    always @(posedge clk)
        if(reset) present<=0;
        else if(!hit) begin
            present[idx]<=1;
            tag[idx]<=pc[5:2];
            line[idx]<=rom[pc];
        end
endmodule

module soc_top #(parameter ROM_FILE="firmware/rotate.hex")(
    input clk,reset,output halted,
    input [7:0] port_a,port_b,port_c,input request,
    output reg [7:0] port_d,output reg ack);
    wire [5:0] pc;
    wire [15:0] instruction;
    wire hit,data_we,rd;
    wire [7:0] data_addr,data_out;
    reg [7:0] ram[0:127];
    reg [7:0] mmio,cmd,x,y;
    wire [7:0] data_in=data_addr[7] ? mmio : ram[data_addr[6:0]];
    Memory_Top #(ROM_FILE) fetch(clk,reset,pc,hit,instruction);
    cpu_core core(clk,reset,hit,instruction,data_in,pc,data_addr,
                  data_out,data_we,rd,halted);
    always @* case(data_addr)
        8'h80: mmio=cmd;
        8'h81: mmio=x;
        8'h82: mmio=y;
        8'h83: mmio=port_d;
        default: mmio=0;
    endcase
    // One-cycle request strobes. D completes one transaction.
    always @(posedge clk) begin
        ack<=0;
        if(reset) begin
            cmd<=0; x<=0; y<=0; port_d<=0;
        end else begin
            if(request && cmd==0 && port_a>=1 && port_a<=5) begin
                cmd<=port_a; x<=port_b; y<=port_c;
            end
            if(data_we && !data_addr[7]) ram[data_addr[6:0]]<=data_out;
            if(data_we && data_addr==8'h83) begin
                port_d<=data_out; ack<=1; cmd<=0;
            end
        end
    end
endmodule
