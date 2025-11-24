`timescale 1ps / 1ps

module task4(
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
    logic [7:0] ct_addr, ct_rddata;
    logic crack_en, crack_rdy, key_valid;
    logic [23:0] key;
    logic [3:0] digit0, digit1, digit2, digit3, digit4, digit5;

    assign rst_n = KEY[3];


    // state declaration
    typedef enum logic [1:0] {
        RESET,
        READY,
        CRACK_RUNNING,
        CRACK_DONE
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
                if (crack_rdy) nextState = READY;
                else nextState = RESET;
            end

            // assert en for one cycle
            READY: begin
                nextState = CRACK_RUNNING;
            end

            // wait for crack to finish (wait until rdy)
            CRACK_RUNNING: begin
                if (crack_rdy) nextState = CRACK_DONE;
                else nextState = CRACK_RUNNING;
            end

            // finished running CRACK, display results
            CRACK_DONE: begin
                nextState = CRACK_DONE;
            end

            default: nextState = currState;
        endcase
    end

    // en logic
    always_comb begin
        crack_en = 1'b0; // default
        unique case (currState)
            RESET:         crack_en = 1'b0;
            READY:         crack_en = 1'b1;
            CRACK_RUNNING:  crack_en = 1'b0;
            CRACK_DONE:     crack_en = 1'b0;
            default:       crack_en = 1'b0;
        endcase
    end

    always_ff @(posedge CLOCK_50 or negedge rst_n) begin
        if (!rst_n) begin
            digit0 <= 4'h0;
            digit1 <= 4'h0;
            digit2 <= 4'h0;
            digit3 <= 4'h0;
            digit4 <= 4'h0;
            digit5 <= 4'h0;
        end else begin
            if (key_valid) begin
                digit0 <= key[3:0];
                digit1 <= key[7:4];
                digit2 <= key[11:8];
                digit3 <= key[15:12];
                digit4 <= key[19:16];
                digit5 <= key[23:20];
            end
        end
    end
    // HEX outputs
    localparam logic [6:0] SEG_DASH  = 7'b1111110; // ------
    localparam logic [6:0] SEG_BLANK = 7'b1111111; // blank
    always_comb begin
        // defaults
        HEX0 = SEG_BLANK;
        HEX1 = SEG_BLANK;
        HEX2 = SEG_BLANK;
        HEX3 = SEG_BLANK;
        HEX4 = SEG_BLANK;
        HEX5 = SEG_BLANK;

        if (currState == CRACK_DONE) begin
            if (key_valid) begin
                // HEX0
                case (digit0)
                    4'h0: HEX0 = 7'b1000000;
                    4'h1: HEX0 = 7'b1111001;
                    4'h2: HEX0 = 7'b0100100;
                    4'h3: HEX0 = 7'b0110000;
                    4'h4: HEX0 = 7'b0011001;
                    4'h5: HEX0 = 7'b0010010;
                    4'h6: HEX0 = 7'b0000010;
                    4'h7: HEX0 = 7'b1111000;
                    4'h8: HEX0 = 7'b0000000;
                    4'h9: HEX0 = 7'b0010000;
                    4'hA: HEX0 = 7'b0001000;
                    4'hB: HEX0 = 7'b0000011;
                    4'hC: HEX0 = 7'b1000110;
                    4'hD: HEX0 = 7'b0100001;
                    4'hE: HEX0 = 7'b0000110;
                    4'hF: HEX0 = 7'b0001110;
                    default: HEX0 = SEG_BLANK;
                endcase

                // HEX1
                case (digit1)
                    4'h0: HEX1 = 7'b1000000;
                    4'h1: HEX1 = 7'b1111001;
                    4'h2: HEX1 = 7'b0100100;
                    4'h3: HEX1 = 7'b0110000;
                    4'h4: HEX1 = 7'b0011001;
                    4'h5: HEX1 = 7'b0010010;
                    4'h6: HEX1 = 7'b0000010;
                    4'h7: HEX1 = 7'b1111000;
                    4'h8: HEX1 = 7'b0000000;
                    4'h9: HEX1 = 7'b0010000;
                    4'hA: HEX1 = 7'b0001000;
                    4'hB: HEX1 = 7'b0000011;
                    4'hC: HEX1 = 7'b1000110;
                    4'hD: HEX1 = 7'b0100001;
                    4'hE: HEX1 = 7'b0000110;
                    4'hF: HEX1 = 7'b0001110;
                    default: HEX1 = SEG_BLANK;
                endcase

                // HEX2
                case (digit2)
                    4'h0: HEX2 = 7'b1000000;
                    4'h1: HEX2 = 7'b1111001;
                    4'h2: HEX2 = 7'b0100100;
                    4'h3: HEX2 = 7'b0110000;
                    4'h4: HEX2 = 7'b0011001;
                    4'h5: HEX2 = 7'b0010010;
                    4'h6: HEX2 = 7'b0000010;
                    4'h7: HEX2 = 7'b1111000;
                    4'h8: HEX2 = 7'b0000000;
                    4'h9: HEX2 = 7'b0010000;
                    4'hA: HEX2 = 7'b0001000;
                    4'hB: HEX2 = 7'b0000011;
                    4'hC: HEX2 = 7'b1000110;
                    4'hD: HEX2 = 7'b0100001;
                    4'hE: HEX2 = 7'b0000110;
                    4'hF: HEX2 = 7'b0001110;
                    default: HEX2 = SEG_BLANK;
                endcase

                // HEX3
                case (digit3)
                    4'h0: HEX3 = 7'b1000000;
                    4'h1: HEX3 = 7'b1111001;
                    4'h2: HEX3 = 7'b0100100;
                    4'h3: HEX3 = 7'b0110000;
                    4'h4: HEX3 = 7'b0011001;
                    4'h5: HEX3 = 7'b0010010;
                    4'h6: HEX3 = 7'b0000010;
                    4'h7: HEX3 = 7'b1111000;
                    4'h8: HEX3 = 7'b0000000;
                    4'h9: HEX3 = 7'b0010000;
                    4'hA: HEX3 = 7'b0001000;
                    4'hB: HEX3 = 7'b0000011;
                    4'hC: HEX3 = 7'b1000110;
                    4'hD: HEX3 = 7'b0100001;
                    4'hE: HEX3 = 7'b0000110;
                    4'hF: HEX3 = 7'b0001110;
                    default: HEX3 = SEG_BLANK;
                endcase

                // HEX4
                case (digit4)
                    4'h0: HEX4 = 7'b1000000;
                    4'h1: HEX4 = 7'b1111001;
                    4'h2: HEX4 = 7'b0100100;
                    4'h3: HEX4 = 7'b0110000;
                    4'h4: HEX4 = 7'b0011001;
                    4'h5: HEX4 = 7'b0010010;
                    4'h6: HEX4 = 7'b0000010;
                    4'h7: HEX4 = 7'b1111000;
                    4'h8: HEX4 = 7'b0000000;
                    4'h9: HEX4 = 7'b0010000;
                    4'hA: HEX4 = 7'b0001000;
                    4'hB: HEX4 = 7'b0000011;
                    4'hC: HEX4 = 7'b1000110;
                    4'hD: HEX4 = 7'b0100001;
                    4'hE: HEX4 = 7'b0000110;
                    4'hF: HEX4 = 7'b0001110;
                    default: HEX4 = SEG_BLANK;
                endcase

                // HEX5
                case (digit5)
                    4'h0: HEX5 = 7'b1000000;
                    4'h1: HEX5 = 7'b1111001;
                    4'h2: HEX5 = 7'b0100100;
                    4'h3: HEX5 = 7'b0110000;
                    4'h4: HEX5 = 7'b0011001;
                    4'h5: HEX5 = 7'b0010010;
                    4'h6: HEX5 = 7'b0000010;
                    4'h7: HEX5 = 7'b1111000;
                    4'h8: HEX5 = 7'b0000000;
                    4'h9: HEX5 = 7'b0010000;
                    4'hA: HEX5 = 7'b0001000;
                    4'hB: HEX5 = 7'b0000011;
                    4'hC: HEX5 = 7'b1000110;
                    4'hD: HEX5 = 7'b0100001;
                    4'hE: HEX5 = 7'b0000110;
                    4'hF: HEX5 = 7'b0001110;
                    default: HEX5 = SEG_BLANK;
                endcase

            end else begin
                // no valid key found
                HEX0 = SEG_DASH;
                HEX1 = SEG_DASH;
                HEX2 = SEG_DASH;
                HEX3 = SEG_DASH;
                HEX4 = SEG_DASH;
                HEX5 = SEG_DASH;
            end
        end
    end

    // LED indicators
    always_comb begin
        LEDR = 10'b0;
        LEDR[0] = crack_rdy;
        LEDR[1] = key_valid;
        case (currState)
            RESET:         LEDR[2] = 1'b1;
            READY:         LEDR[3] = 1'b1;
            CRACK_RUNNING: LEDR[4] = 1'b1;
            CRACK_DONE:    LEDR[5] = 1'b1;
            default: ;
        endcase
    end

    ct_mem ct(
        .address(ct_addr),
        .clock  (CLOCK_50),
        .data   (8'b0),
        .wren   (1'b0),
        .q      (ct_rddata)
        );

    crack c(
        .clk       (CLOCK_50),
        .rst_n     (rst_n),
        .en        (crack_en),
        .rdy       (crack_rdy),
        .key       (key),
        .key_valid (key_valid),
        .ct_addr   (ct_addr),
        .ct_rddata (ct_rddata)
        );

endmodule: task4
