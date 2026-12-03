module uart_rx (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [15:0] clks_per_bit,
    input  logic        rx_serial,
    output logic [7:0]  rx_data,
    output logic        rx_valid,
    output logic        rx_error
);

    typedef enum logic [1:0] {
        IDLE  = 2'b00,
        START = 2'b01,
        DATA  = 2'b10,
        STOP  = 2'b11
    } state_t;

    state_t state;
    logic [15:0] clk_cnt;
    logic [2:0]  bit_idx;
    logic [7:0]  rx_shift;
    logic        rx_sync_1, rx_sync_2;

    // 2-FF Synchronizer for incoming asynchronous serial line
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync_1 <= 1'b1; // Idle high
            rx_sync_2 <= 1'b1;
        end else begin
            rx_sync_1 <= rx_serial;
            rx_sync_2 <= rx_sync_1;
        end
    end

    // Main Receiver FSM
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= IDLE;
            clk_cnt  <= '0;
            bit_idx  <= '0;
            rx_shift <= '0;
            rx_data  <= '0;
            rx_valid <= 1'b0;
            rx_error <= 1'b0;
        end else begin
            rx_valid <= 1'b0;
            rx_error <= 1'b0;

            case (state)
                IDLE: begin
                    clk_cnt <= '0;
                    bit_idx <= '0;
                    if (rx_sync_2 == 1'b0) begin
                        state <= START;
                    end
                end

                START: begin
                    if (clk_cnt < ((clks_per_bit - 1) / 2)) begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end else begin
                        clk_cnt <= '0;
                        if (rx_sync_2 == 1'b0) begin
                            state <= DATA;
                        end else begin
                            state <= IDLE;
                        end
                    end
                end

                DATA: begin
                    if (clk_cnt < (clks_per_bit - 1)) begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end else begin
                        clk_cnt <= '0;
                        rx_shift[bit_idx] <= rx_sync_2;
                        if (bit_idx < 3'd7) begin
                            bit_idx <= bit_idx + 1'b1;
                        end else begin
                            bit_idx <= '0;
                            state   <= STOP;
                        end
                    end
                end

                STOP: begin
                    if (clk_cnt < (clks_per_bit - 1)) begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end else begin
                        clk_cnt <= '0;
                        if (rx_sync_2 == 1'b1) begin
                            rx_data  <= rx_shift;
                            rx_valid <= 1'b1;
                        end else begin
                            rx_error <= 1'b1;
                        end
                        state <= IDLE;
                    end
                end

                default: begin
                    clk_cnt <= '0;
                    bit_idx <= '0;
                    state   <= IDLE;
                end
            endcase
        end
    end

endmodule
