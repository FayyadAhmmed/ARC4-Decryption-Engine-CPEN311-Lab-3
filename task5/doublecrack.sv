// This is a systemverilog module that runs two crack modules to decrypt a cyphertext

`timescale 1ps / 1ps

module doublecrack(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        en,
    output logic        rdy,
    output logic [23:0] key,
    output logic        key_valid,

    output logic [7:0]  ct_addr,
    input  logic [7:0]  ct_rddata
    );

    // internal signal definitions
    //           crack1 ct     crack2 ct     local ct1   local ct2   crack1 pt     crack2 pt     local pt
    logic        c1_en,        c2_en;                                                                        // en
    logic        c1_rdy,       c2_rdy;                                                                       // rdy
    logic [7:0]  c1_ct_addr,   c2_ct_addr,   ct1_addr,   ct2_addr,   c1_pt_addr,   c2_pt_addr,   pt_addr;    // addr
    logic [7:0]                              ct1_wrdata, ct2_wrdata,                             pt_wrdata;  // wrdata
    logic                                    ct1_wren,   ct2_wren,                               pt_wren;    // wren
    logic [7:0]  c1_ct_rddata, c2_ct_rddata, ct1_rddata, ct2_rddata, c1_pt_rddata, c2_pt_rddata, pt_rddata;  // rddata
    logic [23:0] c1_key,       c2_key;
    logic        c1_key_valid, c2_key_valid;

    // registers to keep track of i (position for copying ct and pt) and crack_n (which core cracked successfully)
    logic [7:0] i;
    logic [1:0] crack_n;

    // state declaration
    typedef enum logic [3:0] {
        RESET,
        READY,
        READ_CT,
        WRITE_CT,
        CRACK_START,
        CRACK_RUNNING,
        CRACK1_DONE,
        CRACK2_DONE,
        SIGNAL_PT,
        WRITE_PT,
        FOUND
    } state_t;

    state_t curr_state, next_state;

    // next state transition
    always_ff @(posedge clk) begin
        if(!rst_n) begin
            curr_state <= RESET;
        end else begin
            curr_state <= next_state;
        end
    end

    // state transition logic
    always_comb begin
        // hold current state by default
        next_state = curr_state;

        case (curr_state)
            // move to READY when ready
            RESET: begin
                if (c1_rdy && c2_rdy) next_state = READY;
                else next_state = RESET;
            end

            // wait for en input in READY state
            READY: begin
                if (en) next_state = READ_CT;
                else next_state = READY;
            end

            // send signal to read ct[i], move to WRITE_CT
            READ_CT: begin
                next_state = WRITE_CT;
            end

            // write to local ct1[i] and ct2[i], move to CRACK_START when done
            WRITE_CT: begin
                if (i == 8'd255) next_state = CRACK_START;
                else next_state = READ_CT;
            end

            // start crack engines (assert c1_en and c2_en)
            CRACK_START: begin
                next_state = CRACK_RUNNING;
            end

            // wait for crack to finish, move to appropriate state
            CRACK_RUNNING: begin
                if      (c1_rdy && c1_key_valid) next_state = CRACK1_DONE;   // c1 found key
                else if (c2_rdy && c2_key_valid) next_state = CRACK2_DONE;   // c2 found key
                else if (c1_rdy && c2_rdy)       next_state = READY;         // key does not exist
                else                             next_state = CRACK_RUNNING; // crack still running
            end

            // set crack_n = 1, move to SIGNAL_PT
            CRACK1_DONE: begin
                next_state = SIGNAL_PT;
            end

            // set crack_n = 2, move to SIGNAL_PT;
            CRACK2_DONE: begin
                next_state = SIGNAL_PT;
            end

            // send signal to read from crack internal pt, move to WRITE_PT
            SIGNAL_PT: begin
                next_state = WRITE_PT;
            end

            // write to local pt, move to FOUND when done
            WRITE_PT: begin
                if (i == 8'd255) next_state = FOUND;
                else next_state = SIGNAL_PT;
            end

            // key found: set key_valid, move to READY
            FOUND: begin
                next_state = READY;
            end

            default: ;
        endcase
    end

    // counter and key_valid logic
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            // reset all counters and registers
            i <= 8'd0;
            crack_n <= 8'd0;
            key_valid <= 1'b0;
        end else begin
            case (curr_state)

                // reset all counters
                READY: begin
                    i <= 8'd0;
                end

                // send signal to read ct[i], deassert key_valid
                READ_CT: begin
                    key_valid <= 1'b0;
                end

                // ct_rddata now contains ct[i], write to local ct_mems, increment i
                WRITE_CT: begin
                    i <= i + 8'd1;
                end

                // crack complete, set cracn_n to 1, reset i
                CRACK1_DONE: begin
                    crack_n <= 2'd1;
                    i <= 8'd0;
                end

                // crack complete, set cracn_n to 2, reset i
                CRACK2_DONE: begin
                    crack_n <= 2'd2;
                    i <= 8'd0;
                end

                // send signal to read internal pt
                SIGNAL_PT: ;

                // write to local pt, increment i
                WRITE_PT: begin
                    i <= i + 8'd1;
                end

                // key found, set key_valid and key
                FOUND: begin
                    key_valid <= 1'b1;
                    case (crack_n)
                        2'd1: key <= c1_key;
                        2'd2: key <= c2_key;
                        default: ;
                    endcase
                end

                default: ;
            endcase
        end
    end

    // output logic
    always_comb begin

        // default
        rdy = 1'b0;
        c1_en = 1'b0;
        c2_en = 1'b0;

        c1_ct_rddata = 8'b0;
        c1_pt_addr = 8'b0;

        c2_ct_rddata = 8'b0;
        c2_pt_addr = 8'b0;

        ct_addr = 8'b0;

        ct1_addr = 8'b0;
        ct1_wrdata = 8'b0;
        ct1_wren = 1'b0;

        ct2_addr = 8'b0;
        ct2_wrdata = 8'b0;
        ct2_wren = 1'b0;

        pt_addr = 8'b0;
        pt_wrdata = 8'b0;
        pt_wren = 1'b0;

        case (curr_state)

            // assert rdy
            READY: begin
                rdy = 1'b1;
            end

            // send signal to read ct[i]
            READ_CT: begin
                ct_addr = i;
            end

            // ct_rddata now contains ct[i], send signal to write to local ct_mems
            WRITE_CT: begin
                ct1_addr = i;
                ct1_wrdata = ct_rddata;
                ct1_wren = 1'b1;

                ct2_addr = i;
                ct2_wrdata = ct_rddata;
                ct2_wren = 1'b1;
            end

            // assert c1_en and c2_en for one cycle
            CRACK_START: begin
                c1_en = 1'b1;
                c2_en = 1'b1;
            end

            // let crack modules drive the local ct_mems
            CRACK_RUNNING: begin
                ct1_addr = c1_ct_addr;
                c1_ct_rddata = ct1_rddata;
                ct2_addr = c2_ct_addr;
                c2_ct_rddata = ct2_rddata;
            end

            // send signal to read internal pt_mem[i]
            SIGNAL_PT: begin
                case (crack_n)
                    2'd1: c1_pt_addr = i;
                    2'd2: c2_pt_addr = i;
                    default: ;
                endcase
            end

            // send signal to write to local pt_mem
            WRITE_PT: begin
                pt_addr = i;
                pt_wren = 1'b1;
                case (crack_n)
                    2'd1: pt_wrdata = c1_pt_rddata;
                    2'd2: pt_wrdata = c2_pt_rddata;
                    default: ;
                endcase
            end

            default: ;
        endcase

    end

    // this memory must have the length-prefixed plaintext if key_valid
    pt_mem pt(
        .address(pt_addr),
        .clock  (clk),
        .data   (pt_wrdata),
        .wren   (pt_wren),
        .q      (pt_rddata)
        );

    ct_mem ct1(
        .address(ct1_addr),
        .clock  (clk),
        .data   (ct1_wrdata),
        .wren   (ct1_wren),
        .q      (ct1_rddata)
        );

    ct_mem ct2(
        .address(ct2_addr),
        .clock  (clk),
        .data   (ct2_wrdata),
        .wren   (ct2_wren),
        .q      (ct2_rddata)
        );

    // for this task only, you may ADD ports to crack
    crack c1(
        .clk           (clk),
        .rst_n         (rst_n),
        .en            (c1_en),
        .rdy           (c1_rdy),

        .key           (c1_key),
        .key_valid     (c1_key_valid),
        .key_init      (24'h0),
        .key_step      (24'h2),

        .ext_pt_addr   (c1_pt_addr),
        .ext_pt_rddata (c1_pt_rddata),

        .ct_addr       (c1_ct_addr),
        .ct_rddata     (c1_ct_rddata)
        );

    crack c2(
        .clk           (clk),
        .rst_n         (rst_n),
        .en            (c2_en),
        .rdy           (c2_rdy),

        .key           (c2_key),
        .key_valid     (c2_key_valid),
        .key_init      (24'h1),
        .key_step      (24'h2),

        .ext_pt_addr   (c2_pt_addr),
        .ext_pt_rddata (c2_pt_rddata),

        .ct_addr       (c2_ct_addr),
        .ct_rddata     (c2_ct_rddata)
        );

endmodule: doublecrack
