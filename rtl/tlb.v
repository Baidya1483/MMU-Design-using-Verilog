// rtl/tlb.v
module tlb #(
    parameter VAW = 32,
    parameter PAW = 32,
    parameter ASIDW = 8,
    parameter SETS = 16,
    parameter WAYS = 4
)(
    input  wire              clk,
    input  wire              rst_n,
    input  wire              en,          
    // Lookup Interface
    input  wire [VAW-13:0]   vpn,         
    input  wire [ASIDW-1:0]  asid,        
    output reg               hit,         
    output reg  [PAW-13:0]   ppn,         
    output reg               perm_r, perm_w, perm_x, perm_u, valid, 
    // Refill Engine Interface
    input  wire              refill,      
    input  wire [VAW-13:0]   rf_vpn,      
    input  wire [ASIDW-1:0]  rf_asid,     
    input  wire [PAW-13:0]   rf_ppn,      
    input  wire              rf_r, rf_w, rf_x, rf_u, rf_v 
);
    localparam IDXW = $clog2(SETS); 
    wire [IDXW-1:0] idx = vpn[IDXW-1:0]; 

    // Hardware Memory Storage Arrays
    reg [VAW-13:0]   tag      [0:SETS-1][0:WAYS-1]; 
    reg [ASIDW-1:0]  tag_asid [0:SETS-1][0:WAYS-1]; 
    reg              vbit     [0:SETS-1][0:WAYS-1]; 
    reg [PAW-13:0]   data_ppn [0:SETS-1][0:WAYS-1]; 
    reg              pR       [0:SETS-1][0:WAYS-1]; 
    reg              pW       [0:SETS-1][0:WAYS-1]; 
    reg              pX       [0:SETS-1][0:WAYS-1]; 
    reg              pU       [0:SETS-1][0:WAYS-1]; 
    reg [WAYS-2:0]   plru     [0:SETS-1];           

    integer w;

    // Combinational Tag Matching Logic Block
    always @(*) begin
        hit    = 1'b0;
        ppn    = { (PAW-12){1'b0} };
        perm_r = 1'b0; perm_w = 1'b0; perm_x = 1'b0; perm_u = 1'b0;
        valid  = 1'b0;
        
        for (w = 0; w < WAYS; w = w + 1) begin
            if (vbit[idx][w] && (tag[idx][w] == vpn) && (tag_asid[idx][w] == asid)) begin
                hit    = 1'b1; 
                ppn    = data_ppn[idx][w]; 
                perm_r = pR[idx][w]; 
                perm_w = pW[idx][w]; 
                perm_x = pX[idx][w]; 
                perm_u = pU[idx][w]; 
                valid  = 1'b1; 
            end
        end
    end

    // Tree-PLRU Update Function on Hit Path
    function [WAYS-2:0] plru_on_hit(input [WAYS-2:0] current_state, input integer way_idx);
    begin
        plru_on_hit = current_state;
        plru_on_hit[2] = (way_idx < 2) ? 1'b1 : 1'b0; 
        if (way_idx < 2)
            plru_on_hit[1] = (way_idx == 0) ? 1'b1 : 1'b0; 
        else
            plru_on_hit[0] = (way_idx == 2) ? 1'b1 : 1'b0; 
    end
    endfunction

    // Tree-PLRU Selection Function to Identify Eviction Targets
    function integer plru_pick(input [WAYS-2:0] current_state);
    begin
        if (current_state[2]) 
            plru_pick = current_state[0] ? 3 : 2; 
        else
            plru_pick = current_state[1] ? 1 : 0; 
    end
    endfunction

    // Sequential Management Block for Cache Refills & Tracking Updates
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            integer i, j;
            for (i = 0; i < SETS; i = i + 1) begin
                plru[i] <= { (WAYS-1){1'b0} }; 
                for (j = 0; j < WAYS; j = j + 1) begin
                    vbit[i][j] <= 1'b0; 
                end
            end
        end else if (en) begin 
            if (hit) begin 
                for (w = 0; w < WAYS; w = w + 1) begin 
                    if (vbit[idx][w] && (tag[idx][w] == vpn) && (tag_asid[idx][w] == asid)) begin 
                        plru[idx] <= plru_on_hit(plru[idx], w); 
                    end
                end
            end
            
            if (refill) begin 
                tag[idx][plru_pick(plru[idx])]      <= rf_vpn; 
                tag_asid[idx][plru_pick(plru[idx])] <= rf_asid; 
                data_ppn[idx][plru_pick(plru[idx])] <= rf_ppn; 
                pR[idx][plru_pick(plru[idx])]       <= rf_r; 
                pW[idx][plru_pick(plru[idx])]       <= rf_w; 
                pX[idx][plru_pick(plru[idx])]       <= rf_x; 
                pU[idx][plru_pick(plru[idx])]       <= rf_u; 
                vbit[idx][plru_pick(plru[idx])]     <= rf_v; 
                plru[idx]                           <= plru_on_hit(plru[idx], plru_pick(plru[idx])); 
            end
        end
    end
endmodule