`timescale 1ns/1ps

module rotate_tb;
    reg clk = 1'b0;
    reg reset = 1'b1;
    wire halted;
    integer length, shift;
    integer passed = 0;
    reg trace_enabled;

    `ifdef MANUAL
    soc_top #(.ROM_FILE("firmware/manual.hex")) dut (.clk(clk), .reset(reset), .halted(halted));
    `else
    soc_top #(.ROM_FILE("build/rotate.hex")) dut (.clk(clk), .reset(reset), .halted(halted));
    `endif

    always #5 clk = ~clk;

    task check_rotation;
        input integer n;
        input integer k;
        input integer from_file;
        integer index, source_index, cycles, effective_shift;
        reg [7:0] original [0:127];
        begin
            @(negedge clk);
            reset = 1'b1;
            for (index = 0; index < 128; index = index + 1)
                dut.ram[index] = 8'hA5;

            if (from_file) begin
                $readmemb("firmware/example_ram.bin", dut.ram);
                if (dut.ram[0] !== n[7:0] || dut.ram[1] !== k[7:0])
                    $fatal(1, "Invalid demo fixture header");
            end else begin
                dut.ram[0] = n[7:0];
                dut.ram[1] = k[7:0];
                for (index = 0; index < n; index = index + 1)
                    dut.ram[32 + index] = (index * 29 + n * 7 + k) & 255;
            end

            for (index = 0; index < 128; index = index + 1)
                original[index] = dut.ram[index];

            @(negedge clk);
            reset = 1'b0;
            cycles = 0;
            while (halted !== 1'b1 && cycles < 3000) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            if (halted !== 1'b1)
                $fatal(1, "Timeout: N=%0d K=%0d", n, k);

            effective_shift = k % n;
            for (index = 0; index < n; index = index + 1) begin
                source_index = (index + n - effective_shift) % n;
                if (dut.ram[64 + index] !== original[32 + source_index])
                    $fatal(1, "N=%0d K=%0d: output[%0d]=%0d, expected %0d",
                           n, k, index, dut.ram[64 + index], original[32 + source_index]);
            end

            for (index = 0; index < 128; index = index + 1) begin
                if ((index < 64 || index >= 64 + n) && dut.ram[index] !== original[index])
                    $fatal(1, "N=%0d K=%0d: RAM[%0h] changed outside output", n, k, index);
            end

            if (from_file) begin
                $display("Demo N=4 K=1: [%0d, %0d, %0d, %0d]",
                         dut.ram[64], dut.ram[65], dut.ram[66], dut.ram[67]);
            end
            passed = passed + 1;
        end
    endtask

    initial begin
        trace_enabled = $test$plusargs("trace");
        if (trace_enabled) begin
            $dumpfile("build/rotate.vcd");
            $dumpvars(0, dut);
        end

        check_rotation(4, 1, 1);
        if ($test$plusargs("demo")) $finish;
        // Keep the waveform short: it covers only the manual-trace example.
        if (trace_enabled)
            $dumpoff;

        for (length = 1; length <= 32; length = length + 1)
            for (shift = 0; shift <= 255; shift = shift + 1)
                check_rotation(length, shift, 0);

        $display("PASS: %0d rotation cases; RAM outside output preserved", passed);
        $finish;
    end
endmodule
