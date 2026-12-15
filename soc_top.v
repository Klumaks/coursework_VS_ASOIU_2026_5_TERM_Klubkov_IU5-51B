`timescale 1ns/1ps

module soc_top #(
    parameter ROM_FILE = "rotate.hex"
) (
    input wire clk,
    input wire reset,
    output wire halted
);
    wire [5:0] pc;
    wire [7:0] data_addr, data_out, data_in;
    wire data_we;
    reg [15:0] rom [0:63];
    reg [7:0] ram [0:127];
    integer address;

    initial begin
        // Unused ROM locations contain HALT.
        for (address = 0; address < 64; address = address + 1)
            rom[address] = 16'h0000;
        $readmemh(ROM_FILE, rom);
    end

    assign data_in = data_addr < 8'h80 ? ram[data_addr[6:0]] : 8'h00;

    always @(posedge clk) begin
        if (data_we && data_addr < 8'h80)
            ram[data_addr[6:0]] <= data_out;
    end

    cpu_core core (
        .clk(clk),
        .reset(reset),
        .pc(pc),
        .instruction(rom[pc]),
        .data_addr(data_addr),
        .data_out(data_out),
        .data_in(data_in),
        .data_we(data_we),
        .halted(halted)
    );
endmodule
