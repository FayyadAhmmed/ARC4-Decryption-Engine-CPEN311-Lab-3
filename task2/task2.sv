// This is a top level systemverilog module driving init, ksa, and s-mem

`timescale 1ps / 1ps
`include "../task1/init.sv"

module task2(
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
    logic        clk;                               // clk
    logic        rst_n;                             // rst_n
    logic                init_en,     ksa_en;       // en
    logic                init_rdy,    ksa_rdy;      // rdy
    logic [7:0]  addr,   init_addr,   ksa_addr;     // addr
    logic [7:0]  wrdata, init_wrdata, ksa_wrdata;   // wrdata
    logic        wren,   init_wren,   ksa_wren;     // wren
    logic [7:0]  rddata,              ksa_rddata;   // rddata
    logic [23:0] key;                               // key

    assign clk = CLOCK_50;
    assign rst_n = KEY[3];
    assign key = {14'b0, SW}; // key[23:10] is 0, key[9:0] is SW

    // state declaration
    typedef enum logic [2:0] {
        RESET,
        INIT_START,
        INIT_RUNNING,
        INIT_DONE_KSA_START,
        KSA_RUNNING,
        KSA_DONE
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

            // move to initialise when rdy
            RESET: begin
                if (init_rdy && ksa_rdy) next_state = INIT_START;
                else next_state = RESET;
            end

            // assert init_en for one cycle
            INIT_START: begin
                next_state = INIT_RUNNING;
            end

            // wait for init to finish (wait until init_rdy)
            INIT_RUNNING: begin
                if (init_rdy) next_state = INIT_DONE_KSA_START;
                else next_state = INIT_RUNNING;
            end

            // initialisation complete, assert ksa_en for one cycle
            INIT_DONE_KSA_START: begin
                next_state = KSA_RUNNING;
            end

            // wait for ksa to finish (wait until ksa_rdy)
            KSA_RUNNING: begin
                if (ksa_rdy) next_state = KSA_DONE;
                else next_state = KSA_RUNNING;
            end

            // ksa complete
            KSA_DONE: begin
                next_state = KSA_DONE;
            end

            default: ;
        endcase
    end

    // en logic
    always_comb begin

        // default
        init_en = 1'b0;
        ksa_en  = 1'b0;

        case (curr_state)
            INIT_START:          init_en = 1'b1;
            INIT_DONE_KSA_START: ksa_en  = 1'b1;
            default: ;
        endcase
    end

    // s_mem driver logic
    always_comb begin

        // default
        wren       = 1'b0;
        addr       = 8'b0;
        wrdata     = 8'd0;
        ksa_rddata = 8'b0;

        case (curr_state)
            INIT_RUNNING: begin
                wren   = init_wren;
                addr   = init_addr;
                wrdata = init_wrdata;
            end

            KSA_RUNNING:  begin
                wren       = ksa_wren;
                addr       = ksa_addr;
                wrdata     = ksa_wrdata;
                ksa_rddata = rddata;
            end

            default: ;
        endcase
    end

    s_mem s(
        .address(addr),
        .clock  (clk),
        .data   (wrdata),
        .wren   (wren),
        .q      (rddata)
        );

    init init(
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (init_en),
        .rdy    (init_rdy),
        .addr   (init_addr),
        .wrdata (init_wrdata),
        .wren   (init_wren)
        );

    ksa ksa(
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (ksa_en),
        .rdy    (ksa_rdy),
        .key    (key),
        .addr   (ksa_addr),
        .rddata (ksa_rddata),
        .wrdata (ksa_wrdata),
        .wren   (ksa_wren)
        );

    // turn off all HEX outputs, LEDR[0] lights up when ksa is done
    // display init_rdy on LEDR[2] and ksa_rdy on LEDR[1]
    assign HEX0 = 7'b1111111;
    assign HEX1 = 7'b1111111;
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;
    assign LEDR [9:3] = 7'b0;
    assign LEDR [2] = init_rdy;
    assign LEDR [1] = ksa_rdy;
    assign LEDR [0] = curr_state == KSA_DONE ? 1'b1 : 1'b0;

endmodule: task2
