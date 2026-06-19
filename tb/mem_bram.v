// tb/mem_bram.v
module mem_bram #(
    parameter PAW = 32,
    parameter DEPTH = 4096
)(
    input  wire              clk,
    input  wire              req,
    input  wire [PAW-1:0]    addr,
    output reg               rdy,
    output reg  [31:0]       rdata,
    output reg               err
);
    reg [31:0] mem [0:DEPTH-1]; // [cite: 1326]

    always @(posedge clk) begin
        rdy <= 1'b0; // [cite: 1329]
        err <= 1'b0; // [cite: 1329]
        if (req) begin // [cite: 1330]
            rdata <= mem[addr[13:2]]; // Index parsing address words [cite: 1331]
            rdy   <= 1'b1; // [cite: 1332]
        end
    end
endmodule