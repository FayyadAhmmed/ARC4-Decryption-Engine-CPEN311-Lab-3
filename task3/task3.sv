`timescale 1ps / 1ps

module task3(
    input logic CLOCK_50,
    input logic [3:0] KEY,
    input logic [9:0] SW,
    output logic [6:0] HEX0,
    output logic [6:0] HEX1,
    output logic [6:0] HEX2,
    output logic [6:0] HEX3,
    output logic [6:0] HEX4,
    output logic [6:0] HEX5,
    output logic [9:0] LEDR
    );

    // internal signal definitions
    logic rst_n;
    logic [7:0] ct_addr, pt_addr;
    logic [7:0] pt_wrdata;
    logic pt_wren;
    logic [7:0] ct_rddata, pt_rddata;
    logic arc4_en;
    logic arc4_rdy;
    logic [23:0] key;

    assign rst_n = KEY[3];
    assign key = {14'b0, SW}; // key[23:10] is 0, key[9:0] is SW

    // state declaration
    typedef enum logic [1:0] {
        RESET,
        READY,
        ARC4_RUNNING,
        ARC4_DONE
    } state_t;

    state_t currState, nextState;

    // next state transition
    always_ff @(posedge CLOCK_50) begin
        if(!rst_n) begin
            currState <= RESET;
        end else begin
            currState <= nextState;
        end
    end

    // state transition logic
    always_comb begin
        unique case (currState)

            // move to initialise when rdy
            RESET: begin
                if (arc4_rdy) nextState = READY;
                else nextState = RESET;
            end

            // assert en for one cycle
            READY: begin
                nextState = ARC4_RUNNING;
            end

            // wait for arc4 to finish (wait until rdy)
            ARC4_RUNNING: begin
                if (arc4_rdy) nextState = ARC4_DONE;
                else nextState = ARC4_RUNNING;
            end

            // finished running arc4
            ARC4_DONE: begin
                nextState = ARC4_DONE;
            end

            default: nextState = currState;
        endcase
    end

    // output logic
    always_comb begin
        arc4_en = 1'b0; // default
        unique case (currState)
            RESET:         arc4_en = 1'b0;
            READY:         arc4_en = 1'b1;
            ARC4_RUNNING:  arc4_en = 1'b0;
            ARC4_DONE:     arc4_en = 1'b0;
            default:       arc4_en = 1'b0;
        endcase
    end

    ct_mem ct(
        .address(ct_addr),
        .clock  (CLOCK_50),
        .data   (8'b0),
        .wren   (1'b0),
        .q      (ct_rddata)
        );

    pt_mem pt(
        .address(pt_addr),
        .clock  (CLOCK_50),
        .data   (pt_wrdata),
        .wren   (pt_wren),
        .q      (pt_rddata)
        );

    arc4 a4(
        .clk       (CLOCK_50),
        .rst_n     (rst_n),
        .en        (arc4_en),
        .rdy      (arc4_rdy),
        .key       (key),

        .ct_addr   (ct_addr),
        .ct_rddata (ct_rddata),

        .pt_addr   (pt_addr),
        .pt_rddata (pt_rddata),
        .pt_wrdata (pt_wrdata),
        .pt_wren   (pt_wren)
        );

    // turn off all HEX outputs, display rdy on LEDR(0)
    assign HEX0 = 7'b1111111;
    assign HEX1 = 7'b1111111;
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;
    assign LEDR [9:1] = 9'b0;
    assign LEDR [0] = currState == ARC4_DONE ? arc4_rdy : 1'd0;

endmodule: task3
