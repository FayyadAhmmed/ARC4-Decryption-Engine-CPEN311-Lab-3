`timescale 1ps / 1ps

module tb_rtl_prga();

    // DUT signals
    logic clk;
    logic rst_n;
    logic en;
    logic rdy;
    logic [23:0] key;

    logic [7:0] s_addr;
    logic [7:0] s_rddata;
    logic [7:0] s_wrdata;
    logic s_wren;

    logic [7:0] ct_addr;
    logic [7:0] ct_rddata;

    logic [7:0] pt_addr;
    logic [7:0] pt_rddata;
    logic [7:0] pt_wrdata;
    logic pt_wren;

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

    // RAM initialisation variables
    logic [7:0] j;
    int imod3;
    logic [7:0] tmp;
    logic [7:0] key_byte;
    logic RAM_init;
    logic [7:0] wrdata_init;
    logic [7:0] addr_init;
    logic wren_init;
    // select which memory to init: 0 = s_mem, 1 = ct_mem, 2 = pt_mem
    logic [1:0] init_sel;

    // test variables
    logic [7:0] s_local [256];
    logic [7:0] i_reg, j_reg, k_reg, length;
    logic [7:0] pad_index;
    logic [7:0] pad;
    logic [7:0] length_local;
    int write_len;
    int ct_select;

    // RAMs
    logic [7:0] s_mem [256];
    logic [7:0] ct_mem [256];
    logic [7:0] pt_mem [256];

    // ciphertext arrays
    logic [7:0] ct1 [256];
    logic [7:0] ct2 [256];

    // RAM model
    always_ff @(posedge clk) begin
        // initialisation
        if (RAM_init) begin
            if (wren_init) begin
                case (init_sel)
                    2'd0: s_mem[addr_init] <= wrdata_init;
                    2'd1: ct_mem[addr_init] <= wrdata_init;
                    2'd2: pt_mem[addr_init] <= wrdata_init;
                    default: ;
                endcase
            end
            s_rddata <= s_mem[addr_init];
            ct_rddata <= ct_mem[addr_init];
            pt_rddata <= pt_mem[addr_init];
        end else begin
            // DUT writes
            if (s_wren) s_mem[s_addr] <= s_wrdata;
            if (pt_wren) pt_mem[pt_addr] <= pt_wrdata;

            // DUT reads
            s_rddata <= s_mem[s_addr];
            ct_rddata <= ct_mem[ct_addr];
            pt_rddata <= pt_mem[pt_addr];
        end
    end

    // expected s after KSA
    logic [7:0] expected_s [256];
    // expected plaintext memory
    logic [7:0] expected_pt [256];

    initial begin
        // fill in ciphertext for ct1
        $readmemh("test1.memh", ct1);
        // fill in ciphertext for ct2
        $readmemh("test2.memh", ct2);
    end

    // test
    initial begin
        for (int attempt = 1; attempt <= 2; attempt = attempt + 1) begin
            $display("\n[%0t] Testing prga, attempt %0d:", $time, attempt);

            // select key and ciphertext
            if (attempt == 1) begin
                ct_select = 1;
                key = 24'h1E4600;
            end else begin
                ct_select = 2;
                key = 24'h000018;
            end

            // reset
            rst_n = 1'b0;
            en    = 1'b0;
            $display("[%0t] Resetting RAMs", $time);
            repeat (5) @(posedge clk);
            //----------------------------------------------------------------------------------
            // perform init and ksa, store it in expected_s
            for (int i = 0; i < 256; i = i + 1) begin
                expected_s[i] = i;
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
                j = (j + expected_s[i] + key_byte) & 8'hFF;
                tmp = expected_s[i];
                expected_s[i] = expected_s[j];
                expected_s[j] = tmp;
            end

            // initialize s_mem with expected_s
            RAM_init = 1'b1;
            wren_init = 1'b0;
            init_sel = 2'd0;
            repeat (1) @(posedge clk);
            for (int i = 0; i < 256; i = i + 1) begin
                wrdata_init = expected_s[i];
                addr_init = i;
                wren_init = 1'b1;
                @(posedge clk);
            end
            wren_init = 1'b0;
            @(posedge clk);

            // initialize ct_mem with selected ciphertext (ct1 or ct2)
            init_sel = 2'd1;
            if (ct_select == 1) begin
                // write ct1 into ct_mem
                write_len = ct1[0];
                for (int i = 0; i <= write_len; i = i + 1) begin
                    wrdata_init = ct1[i];
                    addr_init = i;
                    wren_init = 1'b1;
                    @(posedge clk);
                end
            end else begin
                // write ct2 into ct_mem
                write_len = ct2[0];
                for (int i = 0; i <= write_len; i = i + 1) begin
                    wrdata_init = ct2[i];
                    addr_init = i;
                    wren_init = 1'b1;
                    @(posedge clk);
                end
            end
            wren_init = 1'b0;
            @(posedge clk);

            // compute plaintext and save to expected_pt
            for (int i = 0; i < 256; i = i + 1) begin
                s_local[i] = expected_s[i];
            end
            i_reg = 8'd0;
            j_reg = 8'd0;
            k_reg = 8'd1;
            length = ct_mem[0];
            for (int k = 1; k <= length; k = k + 1) begin
                i_reg = (i_reg + 8'd1) & 8'hFF;
                j_reg = (j_reg + s_local[i_reg]) & 8'hFF;
                tmp = s_local[i_reg];
                s_local[i_reg] = s_local[j_reg];
                s_local[j_reg] = tmp;
                pad_index = (s_local[i_reg] + s_local[j_reg]) & 8'hFF;
                pad = s_local[pad_index];
                expected_pt[k] = pad ^ ct_mem[k];
            end
            expected_pt[0] = length;

            // hand over RAM controls to DUT
            RAM_init = 1'b0;
            //-------------------------------------------------------------------------------------------
            rst_n = 1'b1;

            // wait for DUT to assert ready
            wait (rdy == 1'b1);
            $display("[%0t] DUT ready after reset", $time);
            repeat (5) @(posedge clk);
            assert (rdy == 1'b1)
            else $fatal("Test failed. rdy does not hold 5 cycles after reset.");

            // $stop;

            // start prga
            en = 1'b1;
            $display("[%0t] Starting prga (asserted en)", $time);
            @(posedge clk);
            en = 1'b0;

            // wait until writes complete (rdy is asserted)
            repeat (5) @(posedge clk); // avoid conflict with initial rdy signal
            wait (rdy == 1'b1);

            $display("[%0t] PRGA writes complete, verifying pt memory", $time);

            // verify pt_mem matches expected_pt
            length_local = pt_mem[8'd0]; // DUT should have written length to pt[0]
            assert (length_local == expected_pt[0])
            else $fatal("[%0t] Test failed: pt[0] = %0h, expected = %0h", $time, length_local, expected_pt[0]);

            for (int i = 1; i <= length_local; i = i + 1) begin
                assert (pt_mem[i] == expected_pt[i])
                else $fatal("[%0t] Test failed: pt[%0d] = %0h, expected = %0h", $time, i, pt_mem[i], expected_pt[i]);
            end

            assert (rdy == 1'b1)
            else $fatal("[%0t] Test failed. rdy not asserted after completion.", $time);

            repeat (5) @(posedge clk);
            $display("[%0t] Waiting for 5 cycles", $time);

            assert (rdy == 1'b1)
            else $fatal("[%0t] Test failed. rdy not asserted after completion.", $time);

            $display("[%0t] Attempt %0d complete.", $time, attempt);
            // $stop;
        end

        $display("\n[%0t] TEST PASSED", $time);
        $stop;
    end

endmodule: tb_rtl_prga
