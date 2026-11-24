module decoder (
    input  logic [2:0]       a,
    input  logic            en,
    output logic         valid,
    output logic [7:0]     out
    
);
    localparam S_1 = 8'b0000_0001;
    localparam S_2 = 8'b0000_0010;
    localparam S_3 = 8'b0000_0100;
    localparam S_4 = 8'b0000_1000;
    localparam S_5 = 8'b0001_0000;
    localparam S_6 = 8'b0010_0000;
    localparam S_7 = 8'b0100_0000;
    localparam S_8 = 8'b1000_0000;

    always_comb begin
        valid = '0;
        out   = '0;
        if (|a)begin 
            valid = 1'b1;
        end 
        if (en)
            case (a)
            
            0: out = S_1;
            1: out = S_2;
            2: out = S_3;
            3: out = S_4;
            4: out = S_5;
            5: out = S_6;
            6: out = S_7;
            7: out = S_8;
            default: out = S_1;
            endcase

    end 

endmodule 
