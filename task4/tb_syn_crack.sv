`timescale 1ps / 1ps

module tb_syn_crack();

    // DUT signals
    logic clk;
    logic rst_n;
    logic en;
    logic rdy;
    logic [23:0] key;
    logic key_valid;
    logic [7:0] ct_addr;
    logic [7:0] ct_rddata;

    // ciphertext arrays
    logic [7:0] ct1 [256];
    logic [7:0] ct2 [256];

    // ct memory model
    logic [7:0] ct_mem [256];

    // test variables
    int attempt;
    int i;
    int write_len;
    logic [7:0] length_local;

    // instantiate DUT
    crack DUT (
        .clk       (clk),
        .rst_n     (rst_n),
        .en        (en),
        .rdy       (rdy),
        .key       (key),
        .key_valid (key_valid),
        .ct_addr   (ct_addr),
        .ct_rddata (ct_rddata)
    );

    // clock
    initial begin
        clk = 1'b0;
        forever #10 clk = !clk;
    end

    // drive ct_rddata from ct_mem using ct_addr from DUT
    always_ff @(posedge clk) begin
        ct_rddata <= ct_mem[ct_addr];
    end

    // test
    initial begin
        // load ciphertext files
        $readmemh("test3.memh", ct1);
        $readmemh("test4.memh", ct2);

        // test3 then test4
        for (attempt = 1; attempt <= 2; attempt = attempt + 1) begin
            $display("\n[%0t] Testing crack, attempt %0d:", $time, attempt);

            // select and load ciphertext into ct_mem
            if (attempt == 1) begin
                write_len = ct1[0];
                for (i = 0; i <= write_len; i = i + 1) begin
                    ct_mem[i] = ct1[i];
                end
                for (i = write_len + 1; i < 256; i = i + 1) ct_mem[i] = 8'h00;
            end else begin
                write_len = ct2[0];
                for (i = 0; i <= write_len; i = i + 1) begin
                    ct_mem[i] = ct2[i];
                end
                for (i = write_len + 1; i < 256; i = i + 1) ct_mem[i] = 8'h00;
            end

            // reset
            rst_n = 1'b0;
            en    = 1'b0;
            key_valid = 1'b0;
            $display("[%0t] Resetting DUT", $time);
            repeat (5) @(posedge clk);
            rst_n = 1'b1;

            // wait until dut is ready
            wait (rdy == 1'b1);
            $display("[%0t] DUT ready after reset", $time);
            repeat (5) @(posedge clk);
            assert (rdy == 1'b1)
            else $fatal("Test failed. rdy does not hold after reset.");

            // start cracking
            en = 1'b1;
            $display("[%0t] Starting crack (asserted en)", $time);
            @(posedge clk);
            en = 1'b0;

            // wait for rdy to be deasserted, then wait until rdy again
            repeat (100) @(posedge clk);
            wait (rdy == 1'b1);

            if (key_valid != 1'b1) begin
                $fatal("[%0t] Attempt: %0d Key not found", $time, attempt);
            end

            $display("[%0t] Key found: %06h", $time, key);
            repeat (20) @(posedge clk);

            length_local = DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[8'd0];
            $display("[%0t] Captured plaintext length = %0d", $time, length_local);

            // sanity check length
            if (length_local == 8'd0) begin
                $fatal("[%0t] Test failed: captured plaintext length is zero.", $time);
            end

            // verify that all bytes 0..length_local are printable ASCII (0x20..0x7E)
            for (i = 0; i <= length_local; i = i + 1) begin
                logic [7:0] b;
                b = DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i];
                if (!(b >= 8'h20 && b <= 8'h7e)) begin
                    $fatal("[%0t] Test failed: pt[%0d] = %0h is not printable ASCII (expected 20..7E).", $time, i, b);
                end
            end

            $display("[%0t] Attempt %0d passed: plaintext bytes are printable ASCII.", $time, attempt);
            $stop;

            // wait a few cycles before next attempt
            repeat (10) @(posedge clk);
        end

        $display("\n[%0t] ALL TESTS PASSED", $time);
        $stop;
    end

endmodule: tb_syn_crack
