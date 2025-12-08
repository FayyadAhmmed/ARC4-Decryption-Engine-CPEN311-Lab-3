// This is a top level systemverilog module driving arc4, ct-mem, and pt-mem

`timescale 1ps / 1ps

module task3(
    input  logic       CLOCK_50,
    input  logic [3:0] KEY,
    input  logic [9:0] SW,
    output logic [6:0] HEX0,
    output logic [6:0] HEX1,
    output logic [6:0] HEX2,
    output logic [6:0] HEX3,
    output logic [6:0] HEX4,
    output logic [6:0] HEX5,
    output logic [9:0] LEDR
    );

    // internal signal definitions
    logic        clk;                          // clk
    logic        rst_n;                        // rst_n
    logic        en;                           // en
    logic        rdy;                          // rdy
    logic [7:0]         ct_addr,   pt_addr;    // addr
    logic [7:0]                    pt_wrdata;  // wrdata
    logic                          pt_wren;    // wren
    logic [7:0]         ct_rddata, pt_rddata;  // rddata
    logic [23:0] key;                          // key

    assign clk = CLOCK_50;
    assign rst_n = KEY[3];
    assign key = {14'b0, SW}; // key[23:10] is 0, key[9:0] is SW

    // state declaration
    typedef enum logic [1:0] {
        RESET,
        ARC4_START,
        ARC4_RUNNING,
        ARC4_DONE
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

            // move to ARC4_START when rdy
            RESET: begin
                if (rdy) next_state = ARC4_START;
                else next_state = RESET;
            end

            // assert en for one cycle
            ARC4_START: begin
                next_state = ARC4_RUNNING;
            end

            // wait for arc4 to finish (wait until rdy)
            ARC4_RUNNING: begin
                if (rdy) next_state = ARC4_DONE;
                else next_state = ARC4_RUNNING;
            end

            // arc4 complete
            ARC4_DONE: begin
                next_state = ARC4_DONE;
            end

            default: ;
        endcase
    end

    // en logic
    always_comb begin

        // default
        en = 1'b0;

        case (curr_state)
            ARC4_START: en = 1'b1;
            default: ;
        endcase
    end

    ct_mem ct(
        .address(ct_addr),
        .clock  (clk),
        .data   (8'b0),
        .wren   (1'b0),
        .q      (ct_rddata)
        );

    pt_mem pt(
        .address(pt_addr),
        .clock  (clk),
        .data   (pt_wrdata),
        .wren   (pt_wren),
        .q      (pt_rddata)
        );

    arc4 a4(
        .clk       (clk),
        .rst_n     (rst_n),
        .en        (en),
        .rdy       (rdy),
        .key       (key),

        .ct_addr   (ct_addr),
        .ct_rddata (ct_rddata),

        .pt_addr   (pt_addr),
        .pt_rddata (pt_rddata),
        .pt_wrdata (pt_wrdata),
        .pt_wren   (pt_wren)
        );

    // turn off all HEX outputs, LEDR[0] lights up when arc4 is done
    assign HEX0 = 7'b1111111;
    assign HEX1 = 7'b1111111;
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;
    assign LEDR [9:1] = 9'b0;
    assign LEDR [0] = curr_state == ARC4_DONE ? 1'b1 : 1'b0;

endmodule: task3
