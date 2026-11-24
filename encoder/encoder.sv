module encoder (
    input  logic       en,
    input  logic [7:0] a,
    output logic       valid,
    output logic [2:0] out
);
    
    always_comb begin
        valid = '0;
        out   = '0;
        if (|a) begin
            valid = 1'b1;
        end 
        if (en) begin
            out = 3'($unsigned($clog2(a)));
        end
    end  
    
endmodule
