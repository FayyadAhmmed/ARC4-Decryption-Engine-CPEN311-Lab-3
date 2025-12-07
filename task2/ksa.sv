// This is a systemverilog module that performs the second step of
// ARC4 decryption (running the key-scheduling algorithm)

`timescale 1ps / 1ps

module ksa(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        en,
    output logic        rdy,
    input  logic [23:0] key,
    output logic [7:0]  addr,
    input  logic [7:0]  rddata,
    output logic [7:0]  wrdata,
    output logic        wren
    );

    // state declaration
    typedef enum logic [3:0] {
        READY,
        SIGNAL_I,
        READ_I,
        CALCULATE_J,
        SIGNAL_J,
        READ_J,
        WRITE_I,
        WRITE_J,
        RESET
    } state_t;

    state_t curr_state, next_state;

    // counters to keep track of i and j (and imod3, which determines the key_byte)
    logic [7:0] i, j, key_byte;
    logic [1:0] imod3;

    // registers for storing s[i] and s[j]
    logic [7:0] data_i, data_j;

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

            // wait for en input in READY state
            READY: begin
                if (en) next_state = SIGNAL_I;
                else next_state = READY;
            end

            // send signal to read s[i], move to READ_I
            SIGNAL_I: begin
                next_state = READ_I;
            end

            // read s[i], move to CALCULATE_J
            READ_I: begin
                next_state = CALCULATE_J;
            end

            // calculate j, move to SIGNAL_J
            CALCULATE_J: begin
                next_state = SIGNAL_J;
            end

            // send signal to read s[j], move to READ_J
            SIGNAL_J: begin
                next_state = READ_J;
            end

            // read s[j], move to WRITE_I
            READ_J: begin
                next_state = WRITE_I;
            end

            // send signal to write s[i], move to WRITE_J
            WRITE_I: begin
                next_state = WRITE_J;
            end

            // send signal to write s[j], check if i is 255, if not, repeat cycle from SIGNAL_I
            WRITE_J: begin
                if (i == 8'd255) next_state = READY;
                else next_state = SIGNAL_I;
            end

            // stop any running process and get ready
            RESET: begin
                next_state = READY;
            end

            default: ;
        endcase
    end

    // counter logic
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            // reset all counters and registers
            i <= 8'd0;
            j <= 8'd0;
            data_i <= 8'd0;
            data_j <= 8'd0;
            imod3 <= 2'd0;
        end else begin
            case (curr_state)

                // reset all counters
                READY: begin
                    i <= 8'd0;
                    j <= 8'd0;
                    imod3 <= 2'd0;
                end

                // send signal to read s[i]
                SIGNAL_I: ;

                // rddata now contains s[i], read into data_i
                READ_I: begin
                    data_i <= rddata;
                end

                // calculate j
                CALCULATE_J: begin
                    j <= j + data_i + key_byte;
                end

                // send signal to read s[j]
                SIGNAL_J: ;

                // rddata now contains s[j], read into data_j
                READ_J: begin
                    data_j <= rddata;
                end

                // send signal to write to s[i]
                WRITE_I: ;

                // send signal to write to s[j], increment i and imod3
                // easier to maintain seperate counter for imod3 than to calculate imod3 every time
                WRITE_J: begin
                    i <= i + 8'd1;
                    if (imod3 == 2'd2) imod3 <= 2'd0;
                    else imod3 <= imod3 + 2'd1;
                end

                default: ;
            endcase
        end
    end

    // key_byte logic (big-endian)
    always_comb begin
        case (imod3)
            2'd2: key_byte = key[7:0];
            2'd1: key_byte = key[15:8];
            2'd0: key_byte = key[23:16];
            default: key_byte = 8'd0;
        endcase
    end

    // output logic
    always_comb begin
        // default
        rdy    = 1'b0;
        addr   = 8'b0; // value does not matter
        wrdata = 8'b0; // value does not matter
        wren   = 1'b0;

        case (curr_state)

            // assert rdy
            READY: begin
                rdy = 1'b1;
            end

            // send signal to read s[i]
            SIGNAL_I: begin
                addr = i;
            end

            // rddata now contains s[i], read into data_i
            READ_I: ;

            // calculate j
            CALCULATE_J: ;

            // send signal to read s[j]
            SIGNAL_J: begin
                addr = j;
            end

            // rddata now contains s[j], read into data_j
            READ_J: ;

            // send signal to write s[i] with data_j
            WRITE_I: begin
                addr = i;
                wrdata = data_j;
                wren = 1'b1;
            end

            // send signal to write s[j] data_i
            WRITE_J: begin
                addr = j;
                wrdata = data_i;
                wren = 1'b1;
            end

            default: ;
        endcase

    end

endmodule: ksa
