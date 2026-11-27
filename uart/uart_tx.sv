module uart_tx(
    input  logic        clk,
    input  logic        rst_n,
    input  logic [15:0] clks_per_bit, // Baud rate divider  (how long we are holding each signal for)
    input  logic        tx_start,     // Pulse high to send tx_data (the signal that enables us to start the transmission)
    input  logic [7:0]  tx_data,      // Byte to send (the actual message)
    output logic        tx_serial,    // Serial output line (idles HIGH) (the actual data being sent out)
    output logic        tx_busy,      // High while transmitting (like do not disturb sign to alert that transmission is ongoing)
    output logic        tx_done       // 1-cycle pulse when finished (tells rest of system transmission is done )

);
    typedef enum logic [1:0]{  //use enum over parameter for type safety 
        IDLE  = 2'b00,
        START = 2'b01,
        DATA  = 2'b10,
        STOP  = 2'b11
    } state_t;

    state_t state;
    logic [15:0] clk_cnt;
    logic [2:0]  bit_idx;
    logic [7:0]  data_reg;

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin     //active low 0 = rst pressed , 1 = normal rst has not been pressed  
            state     <= IDLE;
            clk_cnt   <= '0;
            bit_idx   <= '0;
            data_reg  <= '0;
            tx_serial <= 1'b1; // UART line MUST idle high!
            tx_busy   <= 1'b0;
            tx_done   <= 1'b0;
        end
        else begin 
            tx_done <= 1'b0; 

            case (state)
                IDLE:   begin 
                    tx_serial <= 1'b1;
                    tx_busy   <= 1'b0;
                    clk_cnt   <= '0;
                    bit_idx   <= '0;
                    if (tx_start) begin 
                        data_reg <= tx_data;
                        tx_busy  <= 1'b1;
                        state    <= START;
                    end else begin
                        tx_busy <= 1'b0;
                    end
                    end
                START:  begin 
                    tx_serial <= 1'b0;
                    tx_busy  <= 1'b1;
                    if (clk_cnt < clks_per_bit - 1)begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end else begin
                        clk_cnt <= '0;
                        state <= DATA;
                    end
                end 
                DATA:   begin
                    tx_serial <= data_reg[bit_idx];
                    if (clk_cnt < clks_per_bit - 1)begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end else begin
                            clk_cnt <= '0;
                            if (bit_idx < 3'd7) begin
                                bit_idx <= bit_idx + 1'b1;
                            end else begin
                                bit_idx <= 0;
                                state <= STOP;   
                            end 
                            end
                    end
                
                STOP:   begin
                    tx_serial <= 1'b1;
                    if (clk_cnt < clks_per_bit - 1)begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end else begin
                            clk_cnt <= '0;
                            tx_busy <= 1'b0;
                            tx_done <= 1'b1;
                            state <= IDLE;   
                    end
                end

                default: begin
                    tx_serial <= 1'b1;
                    tx_busy   <= 1'b0;
                    clk_cnt   <= '0;
                    bit_idx   <= '0;
                    state <= IDLE;
                end
            endcase 
        end 
    end

endmodule 
