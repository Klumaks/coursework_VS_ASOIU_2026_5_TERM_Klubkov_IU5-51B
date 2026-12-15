`timescale 1ns/1ps

module cpu_core (
    input wire clk,
    input wire reset,
    output reg [5:0] pc,
    input wire [15:0] instruction,
    output wire [7:0] data_addr,
    output wire [7:0] data_out,
    input wire [7:0] data_in,
    output wire data_we,
    output reg halted
);
    localparam HALT = 4'h0, LDI = 4'h1, LOAD = 4'h2, STORE = 4'h3,
               ADD = 4'h4, SUB = 4'h5, AND = 4'h6, OR = 4'h7,
               XOR = 4'h8, NOT = 4'h9, JUMP = 4'hA, BEQ = 4'hB, BLTU = 4'hC;

    reg [7:0] registers [0:7];
    wire [3:0] opcode = instruction[15:12];
    wire [2:0] ra = instruction[11:9];
    wire [2:0] rb = instruction[8:6];
    wire [7:0] a = registers[ra];
    wire [7:0] b = registers[rb];
    wire [5:0] target = instruction[5:0];

    reg [7:0] writeback;
    reg write_reg;
    reg [5:0] next_pc;
    reg stop;
    integer index;

    assign data_addr = b;
    assign data_out = a;
    assign data_we = !reset && !halted && opcode == STORE;

    // Decode the instruction and compute the ALU or writeback value.
    always @* begin
        writeback = 8'h00;
        write_reg = 1'b0;
        next_pc = pc + 6'd1;
        stop = 1'b0;
        case (opcode)
            HALT:  stop = 1'b1;
            LDI:   begin write_reg = 1'b1; writeback = instruction[7:0]; end
            LOAD:  begin write_reg = 1'b1; writeback = data_in; end
            STORE: begin end
            ADD:   begin write_reg = 1'b1; writeback = a + b; end
            SUB:   begin write_reg = 1'b1; writeback = a - b; end
            AND:   begin write_reg = 1'b1; writeback = a & b; end
            OR:    begin write_reg = 1'b1; writeback = a | b; end
            XOR:   begin write_reg = 1'b1; writeback = a ^ b; end
            NOT:   begin write_reg = 1'b1; writeback = ~a; end
            JUMP:  next_pc = target;
            BEQ:   if (a == b) next_pc = target;
            BLTU:  if (a < b) next_pc = target;
            default: stop = 1'b1;
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            pc <= 6'h00;
            halted <= 1'b0;
            for (index = 0; index < 8; index = index + 1)
                registers[index] <= 8'h00;
        end else if (!halted) begin
            if (stop) begin
                halted <= 1'b1;
            end else begin
                pc <= next_pc;
                if (write_reg && ra != 3'd0)
                    registers[ra] <= writeback;
            end
        end
    end
endmodule
