`timescale 1ps / 1ps

module tb_rtl_init();

    // DUT signals
    logic clk;
    logic rst_n;
    logic en;
    logic rdy;
    logic [7:0] addr;
    logic [7:0] wrdata;
    logic wren;

    // instantiate DUT
    init DUT (
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (en),
        .rdy    (rdy),
        .addr   (addr),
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

    // test
    initial begin
        for (int attempt = 1; attempt <= 2; attempt++) begin
            $display("\n[%0t] Testing init, attempt %0d:", $time, attempt);

            // reset
            rst_n = 1'b0;
            en    = 1'b0;

            // hold reset for 5 cycles
            $display("[%0t] Resetting", $time);
            repeat (5) @(posedge clk);
            rst_n = 1'b1;

            // wait until rdy
            wait (rdy == 1'b1);
            $display("[%0t] DUT ready after reset", $time);

            repeat (5) @(posedge clk);
            assert (rdy == 1'b1)
            else $fatal("Test failed. rdy does not hold 5 cycles after reset.");

            // start init (hold en for one cycle)
            en = 1'b1;
            $display("[%0t] Starting init (asserted en)", $time);
            @(posedge clk);
            en = 1'b0;

            @(posedge clk); // wait for first output

            // monitor init outputs
            for (cycle = 0; cycle < 256; cycle++) begin
                assert (addr == cycle && wrdata == cycle && wren == 1'b1)
                else $fatal("[%0t] Test failed: addr=%0d, expected=%0d, wrdata=%0d, expected=%0d, wren=%0d, expected=%0d",
                    $time, addr, cycle, wrdata, cycle, wren, 1'b1);

                @(posedge clk);
            end

            // initialisation complete
            $display("[%0t] Init complete", $time);
            assert (wren == 1'b0)
            else $fatal("[%0t] Test failed. wren not deasserted after completion.", $time);

            assert (rdy == 1'b1)
            else $fatal("[%0t] Test failed. rdy not asserted after completion.", $time);

            // wait for 5 cycles
            repeat (5) @(posedge clk);
            $display("[%0t] Waiting for 5 cycles", $time);

            assert (wren == 1'b0)
            else $fatal("[%0t] Test failed. wren not deasserted after completion.", $time);

            assert (rdy == 1'b1)
            else $fatal("[%0t] Test failed. rdy not asserted after completion.", $time);
            $display("[%0t] Attempt %0d complete.", $time, attempt);
        end

        // test reset when init not finished
        $display("\n[%0t] Testing rst_n when init not complete:", $time);
        en = 1'b1;
        $display("[%0t] Starting init (asserted en)", $time);
        @(posedge clk);
        en = 1'b0;

        @(posedge clk); // wait for first output

        // monitor init outputs (only for 50 writes)
            for (cycle = 0; cycle < 50; cycle++) begin
                assert (addr == cycle && wrdata == cycle && wren == 1'b1)
                else $fatal("[%0t] Test failed: addr=%0d, expected=%0d, wrdata=%0d, expected=%0d, wren=%0d, expected=%0d",
                    $time, addr, cycle, wrdata, cycle, wren, 1'b1);

                @(posedge clk);
            end

        // reset
        rst_n = 1'b0;

        // hold reset for 5 cycles
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // check if rdy
        @(posedge clk);
        #1;
        assert (rdy == 1'b1)
        else $fatal("[%0t] Test failed. rdy not asserted after reset.", $time);

        $display("\n[%0t] TEST PASSED", $time);
        $stop;
    end


endmodule: tb_rtl_init
