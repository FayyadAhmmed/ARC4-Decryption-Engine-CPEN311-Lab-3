`timescale 1ps / 1ps
`include "../task1/init.sv"

module task2(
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
    logic [7:0] address, init_addr, ksa_addr;
    logic [7:0] wrdata, init_wrdata, ksa_wrdata;
    logic wren, init_wren, ksa_wren;
    logic [7:0] q, ksa_rddata;
    logic init_en, ksa_en;
    logic init_rdy, ksa_rdy;
    logic [23:0] key;

    assign rst_n = KEY[3];
    assign key = {14'b0, SW}; // key[23:10] is 0, key[9:0] is SW

    // state declaration
    typedef enum logic [2:0] {
        RESET,
        READY_TO_INIT,
        INIT_RUNNING,
        INIT_DONE,
        KSA_RUNNING,
        KSA_DONE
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
                if (init_rdy && ksa_rdy) nextState = READY_TO_INIT;
                else nextState = RESET;
            end

            // assert init_en for one cycle
            READY_TO_INIT: begin
                nextState = INIT_RUNNING;
            end

            // wait for init to finish (wait until init_rdy)
            INIT_RUNNING: begin
                if (init_rdy) nextState = INIT_DONE;
                else nextState = INIT_RUNNING;
            end

            // initialisation complete, assert ksa_en for one cycle
            INIT_DONE: begin
                nextState = KSA_RUNNING;
            end

            // wait for ksa to finish (wait until ksa_rdy)
            KSA_RUNNING: begin
                if (ksa_rdy) nextState = KSA_DONE;
                else nextState = KSA_RUNNING;
            end

            // ksa complete
            KSA_DONE: begin
                nextState = KSA_DONE;
            end

            default: nextState = currState;
        endcase
    end

    // output logic
    always_comb begin
        init_en = 1'b0;
        ksa_en = 1'b0;
        case (currState)
            READY_TO_INIT: init_en = 1'b1;
            INIT_DONE:     ksa_en  = 1'b1;

            default: begin
                init_en = 1'b0;
                ksa_en = 1'b0;
            end
        endcase
    end

    // wren logic
    always_comb begin
        // default
        wren = 1'b0;
        address = 8'b0;
        wrdata = 8'd0;
        ksa_rddata = 8'b0;
        
        case (currState)
            INIT_RUNNING: begin
                wren    = init_wren;
                address = init_addr;
                wrdata  = init_wrdata;
            end

            KSA_RUNNING:  begin
                wren    = ksa_wren;
                address = ksa_addr;
                wrdata  = ksa_wrdata;
                ksa_rddata = q;
            end

            default: begin
                wren = 1'b0;
                address = 8'b0;
                wrdata = 8'd0;
                ksa_rddata = 8'b0;
            end
        endcase
    end

    s_mem s(
        .address(address),
        .clock  (CLOCK_50),
        .data   (wrdata),
        .wren   (wren),
        .q      (q)
        );

    init init(
        .clk    (CLOCK_50),
        .rst_n  (rst_n),
        .en     (init_en),
        .rdy    (init_rdy),
        .addr   (init_addr),
        .wrdata (init_wrdata),
        .wren   (init_wren)
        );

    ksa ksa(
        .clk    (CLOCK_50),
        .rst_n  (rst_n),
        .en     (ksa_en),
        .rdy    (ksa_rdy),
        .key    (key),
        .addr   (ksa_addr),
        .rddata (ksa_rddata),
        .wrdata (ksa_wrdata),
        .wren   (ksa_wren)
        );

    // turn off all HEX outputs, display ksa_rdy on LEDR[0] when done
    // display init_rdy on LEDR[1] and ksa_rdy on LEDR[2]
    assign HEX0 = 7'b1111111;
    assign HEX1 = 7'b1111111;
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;
    assign LEDR [9:3] = 7'b0;
    assign LEDR [0] = currState == KSA_DONE ? ksa_rdy : 1'd0;
    assign LEDR [1] = init_rdy;
    assign LEDR [2] = ksa_rdy;

endmodule: task2
