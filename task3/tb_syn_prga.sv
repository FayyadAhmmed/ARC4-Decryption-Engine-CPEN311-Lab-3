// Testbench to test prga synthesis (same as prga rtl)

`timescale 1ps / 1ps

module tb_syn_prga();

// error signal
    logic err;

    // DUT signals
    logic        clk;
    logic        rst_n;
    logic        en;
    logic        rdy;
    logic [23:0] key;

    logic [7:0]  s_addr;
    logic [7:0]  s_rddata;
    logic [7:0]  s_wrdata;
    logic        s_wren;

    logic [7:0]  ct_addr;
    logic [7:0]  ct_rddata;

    logic [7:0]  pt_addr;
    logic [7:0]  pt_rddata;
    logic [7:0]  pt_wrdata;
    logic        pt_wren;

    // instantiate DUT
    prga DUT (
        .clk      (clk),
        .rst_n    (rst_n),
        .en       (en),
        .rdy      (rdy),
        .key      (key),

        .s_addr   (s_addr),
        .s_rddata (s_rddata),
        .s_wrdata (s_wrdata),
        .s_wren   (s_wren),

        .ct_addr  (ct_addr),
        .ct_rddata(ct_rddata),

        .pt_addr  (pt_addr),
        .pt_rddata(pt_rddata),
        .pt_wrdata(pt_wrdata),
        .pt_wren  (pt_wren)
    );

    // clock
    initial begin
        clk = 1'b0;
        forever #10 clk = !clk;
    end

    // set keys
    logic [23:0] key1, key2;
    assign key1 = 24'h1e4600;
    assign key2 = 24'h000018;

    // s_mem init signals
    logic       init;
    logic [7:0] init_addr;
    logic [7:0] init_wrdata;
    logic       init_wren;

    // s_mem model
    logic [7:0] s_mem [256];
    always_ff @(posedge clk) begin
        if (init) begin
            if (init_wren) s_mem[init_addr] <= init_wrdata;
        end else begin
            if (s_wren) s_mem[s_addr] <= s_wrdata;
        end
        s_rddata <= s_mem[s_addr];
    end

    // pt_mem model
    logic [7:0] pt_mem [256];
    always_ff @(posedge clk) begin
        if (pt_wren) pt_mem[pt_addr] <= pt_wrdata;
        pt_rddata <= pt_mem[pt_addr];
    end

    // ct_mem model
    logic [7:0] ct_mem [256];
    always_ff @(posedge clk) begin
        ct_rddata <= ct_mem[ct_addr];
    end

    // test cyphertexts
    logic [7:0] ct1 [256];
    logic [7:0] ct2 [256];

    // expected_pt calculation variables
    logic [7:0] temporary_s_mem [256];
    logic [7:0] expected_pt_mem [256];
    logic [7:0] j;        // ksa
    int         imod3;    // ksa
    logic [7:0] key_byte; // ksa
    logic [7:0] tmp;      // ksa
    logic [7:0] prga_i, prga_j, length;  // prga

    // test
    initial begin
        // read test cyphertexts
        $readmemh("test1.memh", ct1);
        $readmemh("test2.memh", ct2);

        // begin test
        err   = 1'b0;
        rst_n = 1'b1;
        en    = 1'b0;
        $display("[%0t] Testing prga", $time);
        @(posedge clk);

        for (int test = 1; test <= 2; test++) begin
            $display("\n[%0t] Testing prga, test #%0d:", $time, test);

            // select key and cyphertext
            case (test)
                1: begin
                    key = key1;
                    ct_mem = ct1;
                end
                2: begin
                    key = key2;
                    ct_mem = ct2;
                end

                default: ;
            endcase

            // --------------------------------------------------------------------------------------------
            // calculate expected_pt after running prga

            // run init
            for (int i = 0; i < 256; i = i + 1) begin
                temporary_s_mem[i] = i;
            end

            // run ksa
            j = 8'd0;
            for (int i = 0; i < 256; i = i + 1) begin
                imod3 = i % 3;
                case (imod3)
                    2'd2: key_byte = key[7:0];
                    2'd1: key_byte = key[15:8];
                    2'd0: key_byte = key[23:16];
                    default: key_byte = 8'd0;
                endcase
                j = (j + temporary_s_mem[i] + key_byte) & 8'hFF;
                tmp = temporary_s_mem[i];
                temporary_s_mem[i] = temporary_s_mem[j];
                temporary_s_mem[j] = tmp;
            end

            // initialise s_mem with temporary_s_mem (after running init and ksa)
            $display("[%0t] Initialising s_mem", $time);
            init = 1'b1;
            for (int i = 0; i < 256; i++) begin
                init_wrdata = temporary_s_mem[i];
                init_addr   = i;
                init_wren   = 1'b1;
                @(posedge clk);
            end
            init = 1'b0;

            // run prga
            prga_i = 8'd0;
            prga_j = 8'd0;
            length = ct_mem[0];
            for (int k = 1; k <= length; k = k + 1) begin
                prga_i = (prga_i + 8'd1) & 8'hFF;
                prga_j = (prga_j + temporary_s_mem[prga_i]) & 8'hFF;
                tmp = temporary_s_mem[prga_i];
                temporary_s_mem[prga_i] = temporary_s_mem[prga_j];
                temporary_s_mem[prga_j] = tmp;
                expected_pt_mem[k] = temporary_s_mem[(temporary_s_mem[prga_i] + temporary_s_mem[prga_j]) & 8'hFF] ^ ct_mem[k];
            end
            expected_pt_mem[0] = length;
            // --------------------------------------------------------------------------------------------

            // hold reset for 5 cycles
            rst_n = 1'b0;
            $display("[%0t] Resetting", $time);
            repeat (5) @(posedge clk);
            rst_n = 1'b1;

            // wait until rdy asserted
            wait (rdy == 1'b1);
            $display("[%0t] DUT ready after reset", $time);

            // check if rdy holds after 5 cycles
            repeat (5) @(posedge clk);
            if (rdy != 1'b1) begin
                err = 1'b1;
                $display("[%0t] Error: rdy does not hold 5 cycles after reset.", $time);
                $stop;
            end

            // start prga (hold en for one cycle)
            en = 1'b1;
            $display("[%0t] Starting prga (asserted en)", $time);
            @(posedge clk);
            en = 1'b0;

            // wait for one cycle, then wait until prga completes
            @(posedge clk);
            $display("prga running...");
            wait (rdy == 1'b1);

            // verify memory contents
            $display("[%0t] prga writes complete, verifying memory", $time);
            for (int i = 0; i <= length; i = i + 1) begin
                if (pt_mem[i] != expected_pt_mem[i]) begin
                    err = 1'b1;
                    $display("[%0t] Error: pt_mem content wrong.", $time);
                    $display("pt_mem[%0d] = %0h, expected = %0h", i, pt_mem[i], expected_pt_mem[i]);
                    $stop;
                end
                @(posedge clk);
            end

            $display("[%0t] Memory verification complete", $time);

            // --------------------------------------------------------------------------------------------

            // check wren == 0
            if (s_wren != 1'b0 || pt_wren != 0) begin
                err = 1'b1;
                $display("[%0t] Error: wren is not deasserted after prga is complete.", $time);
                $stop;
            end

            // check rdy == 1
            if (rdy != 1'b1) begin
                err = 1'b1;
                $display("[%0t] Error: rdy is not asserted after prga is complete.", $time);
                $stop;
            end

            // check if wren and rdy maintain their values after 5 cycles
            repeat (5) @(posedge clk);
            if (s_wren != 1'b0 || pt_wren != 0) begin
                err = 1'b1;
                $display("[%0t] Error: wren is not deasserted 5 cycles after prga is complete.", $time);
                $stop;
            end
            if (rdy != 1'b1) begin
                err = 1'b1;
                $display("[%0t] Error: rdy is not asserted 5 cycles after prga is complete.", $time);
            end
        end

        // tests complete
        if (err != 1'b0) begin
            $display("\n[%0t] Test complete. There were failing tests.", $time);
            $stop;
        end else begin
            $display("\n[%0t] Test complete. All tests passed.", $time);
            $stop;
        end
    end

endmodule: tb_syn_prga
