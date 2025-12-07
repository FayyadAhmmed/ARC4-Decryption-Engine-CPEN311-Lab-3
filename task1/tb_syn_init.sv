// Testbench to test init synthesis (same as init rtl)

`timescale 1ps / 1ps

module tb_syn_init();

    // error signal
    logic err;

    // DUT signals
    logic       clk;
    logic       rst_n;
    logic       en;
    logic       rdy;
    logic [7:0] addr;
    logic [7:0] wrdata;
    logic       wren;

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

    // test
    initial begin
        // begin test
        err   = 1'b0;
        rst_n = 1'b1;
        en    = 1'b0;
        $display("[%0t] Testing init", $time);
        @(posedge clk);

        // hold reset for 5 cycles
        rst_n = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // wait until rdy
        wait (rdy == 1'b1);
        $display("[%0t] DUT ready after reset", $time);

        // check if rdy holds after 5 cycles
        repeat (5) @(posedge clk);
        if (rdy != 1'b1) begin
            err = 1'b1;
            $display("[%0t] Error: rdy does not hold 5 cycles after reset.", $time);
            $stop;
        end

        // start init (hold en for one cycle)
        en = 1'b1;
        $display("[%0t] Starting init (asserted en)", $time);
        @(posedge clk);
        en = 1'b0;

        // wait for first output
        @(posedge clk);

        // check outputs
        for (int i = 0; i < 256; i++) begin
            if (addr != i || wrdata != i || wren != 1'b1) begin
                err = 1'b1;
                $display("[%0t] Error: init outputs wrong.", $time);
                $display("addr = %0d, expected = %0d; wrdata = %0d, expected = %0d; wrdata = %0d, expected = 1",
                    addr, i, wrdata, i, wren);
                $stop;
            end
            @(posedge clk);
        end

        // initialisation complete
        $display("[%0t] Init complete", $time);

        // check wren == 0
        if (wren != 1'b0) begin
            err = 1'b1;
            $display("[%0t] Error: wren is not deasserted after init is complete.", $time);
            $stop;
        end

        // check rdy == 1
        if (rdy != 1'b1) begin
            err = 1'b1;
            $display("[%0t] Error: rdy is not asserted after init is complete.", $time);
            $stop;
        end

        // check if wren and rdy maintain their values after 5 cycles
        repeat (5) @(posedge clk);
        if (wren != 1'b0) begin
            err = 1'b1;
            $display("[%0t] Error: wren is not deasserted 5 cycles after init is complete.", $time);
            $stop;
        end
        if (rdy != 1'b1) begin
            err = 1'b1;
            $display("[%0t] Error: rdy is not asserted 5 cycles after init is complete.", $time);
            $stop;
        end

        // ----------------------------------------------------------------------------------------
        // test if rst_n stops running init
        $display("\n[%0t] Testing init with reset before completion", $time);

        // start init (hold en for one cycle)
        en = 1'b1;
        $display("[%0t] Starting init (asserted en)", $time);
        @(posedge clk);
        en = 1'b0;

        // wait for first output
        @(posedge clk);

        // check outputs
        for (int i = 0; i < 50; i++) begin
            if (addr != i || wrdata != i || wren != 1'b1) begin
                err = 1'b1;
                $display("[%0t] Error: init outputs wrong.", $time);
                $display("addr = %0d, expected = %0d; wrdata = %0d, expected = %0d; wrdata = %0d, expected = 1",
                    addr, i, wrdata, i, wren);
                $stop;
            end
            @(posedge clk);
        end

        // hold reset for 5 cycles
        rst_n = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // wait one cycle, then check if rdy
        @(posedge clk);
        $display("[%0t] DUT ready after reset", $time);

        // tests complete
        if (err != 1'b0) begin
            $display("\n[%0t] Test complete. There were failing tests.", $time);
            $stop;
        end else begin
            $display("\n[%0t] Test complete. All tests passed.", $time);
            $stop;
        end
    end


endmodule: tb_syn_init
