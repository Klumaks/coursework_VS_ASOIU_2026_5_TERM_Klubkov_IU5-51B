`timescale 1ns/1ps

module ram_tb;
    localparam [7:0] SOURCE_ADDR = 8'h20;
    localparam [7:0] DEST_ADDR = 8'h40;
    localparam [7:0] SOURCE_VALUE = 8'hA5;
    localparam integer MAX_CYCLES = 16;

    reg clk = 1'b0;
    reg reset = 1'b1;
    wire halted;
    integer cycles;

    soc_top #(.ROM_FILE("firmware/ram_copy.hex")) dut (
        .clk(clk),
        .reset(reset),
        .halted(halted)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/ram_copy.vcd");
        $dumpvars(1, dut);

        dut.ram[SOURCE_ADDR] = SOURCE_VALUE;
        dut.ram[DEST_ADDR] = 8'h00;

        @(negedge clk);
        reset = 1'b0;
        cycles = 0;
        while (halted !== 1'b1 && cycles < MAX_CYCLES) begin
            @(negedge clk);
            cycles = cycles + 1;
        end

        if (halted !== 1'b1)
            $fatal(1, "RAM copy: CPU did not halt within %0d cycles", MAX_CYCLES);
        if (dut.ram[DEST_ADDR] !== SOURCE_VALUE)
            $fatal(1, "RAM copy: RAM[%02h] = %02h, expected %02h",
                   DEST_ADDR, dut.ram[DEST_ADDR], SOURCE_VALUE);
        if (dut.ram[SOURCE_ADDR] !== SOURCE_VALUE)
            $fatal(1, "RAM copy: source RAM[%02h] changed to %02h",
                   SOURCE_ADDR, dut.ram[SOURCE_ADDR]);

        $display("PASS: RAM[%02h] = %02h copied to RAM[%02h], source preserved, halted after %0d cycles",
                 SOURCE_ADDR, SOURCE_VALUE, DEST_ADDR, cycles);
        $finish;
    end
endmodule
