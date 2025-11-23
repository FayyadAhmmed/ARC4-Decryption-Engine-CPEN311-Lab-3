`timescale 1ps / 1ps

module tb_rtl_ksa();

    // DUT signals
    logic clk;
    logic rst_n;
    logic en;
    logic rdy;
    logic [23:0] key;
    logic [7:0] addr;
    logic [7:0] rddata;
    logic [7:0] wrdata;
    logic wren;

    // instantiate DUT
    ksa DUT (
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (en),
        .rdy    (rdy),
        .key    (key),
        .addr   (addr),
        .rddata (rddata),
        .wrdata (wrdata),
        .wren   (wren)
    );

    // clock
    initial begin
        clk = 1'b0;
        forever #10 clk = !clk;
    end

    // test variables
    logic [8:0] cycle;

    // RAM initialisation variables
    logic [7:0] j;
    int imod3;
    logic [7:0] tmp;
    logic [7:0] key_byte;
    logic RAM_init;
    logic [7:0] wrdata_init;
    logic [7:0] addr_init;
    logic wren_init;

    // RAM model
    logic [7:0] ram [256];
    always_ff @(posedge clk) begin
        if (RAM_init) begin
            if (wren_init) ram[addr_init] <= wrdata_init;
            rddata <= ram[addr_init];
        end else begin
            if (wren) ram[addr] <= wrdata;
            rddata <= ram[addr];
        end
    end

    // expected RAM at the end of test with key 00033c
    logic [7:0] expected [256];
    initial begin
        key = 24'h00033c;
        for (int i = 0; i < 256; i = i + 1) begin
            expected[i] = i;
        end
        j = 8'd0;
        for (int i = 0; i < 256; i = i + 1) begin
            imod3 = i % 3;
            case (imod3)
                2'd2: key_byte = key[7:0];
                2'd1: key_byte = key[15:8];
                2'd0: key_byte = key[23:16];
                default: key_byte = 8'd0;
            endcase
            j = (j + expected[i] + key_byte) & 8'hFF;
            tmp = expected[i];
            expected[i] = expected[j];
            expected[j] = tmp;
        end
    end

    initial begin
        for (int attempt = 1; attempt <= 2; attempt = attempt + 1) begin
            $display("\n[%0t] Testing ksa, attempt %0d:", $time, attempt);

            rst_n = 1'b0;
            en    = 1'b0;

            $display("[%0t] Resetting RAM", $time);
            repeat (5) @(posedge clk);
            for (int i = 0; i < 256; i++) begin
                RAM_init = 1'b1;
                wrdata_init = i;
                addr_init = i;
                wren_init = 1'b1;
                @(posedge clk);
            end
            RAM_init = 1'b0;
            rst_n = 1'b1;

            wait (rdy == 1'b1);
            $display("[%0t] DUT ready after reset", $time);

            repeat (5) @(posedge clk);
            assert (rdy == 1'b1)
            else $fatal("Test failed. rdy does not hold 5 cycles after reset.");

            en = 1'b1;
            $display("[%0t] Starting ksa (asserted en)", $time);
            @(posedge clk);
            en = 1'b0;

            @(posedge clk); // wait for first output

            // wait until writes complete
            wait (rdy == 1'b1);

            $display("[%0t] KSA writes complete, verifying memory", $time);

            for (int i = 0; i < 256; i = i + 1) begin
                assert (ram[i] == expected[i])
                else $fatal("[%0t] Test failed: ram[%0d] = %0h, expected = %0h", $time, i, ram[i], expected[i]);
            end

            assert (rdy == 1'b1)
            else $fatal("[%0t] Test failed. rdy not asserted after completion.", $time);

            repeat (5) @(posedge clk);
            $display("[%0t] Waiting for 5 cycles", $time);

            assert (rdy == 1'b1)
            else $fatal("[%0t] Test failed. rdy not asserted after completion.", $time);
            $display("[%0t] Attempt %0d complete.", $time, attempt);
        end

        $display("\n[%0t] TEST PASSED", $time);
        $stop;
    end

endmodule: tb_rtl_ksa
