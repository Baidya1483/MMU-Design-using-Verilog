// rtl/ptw.v
module ptw #(
    parameter VAW = 32,
    parameter PAW = 32
)(
    input  wire              clk,
    input  wire              rst_n,
    input  wire              en,            // Module clock enable [cite: 1169]
    input  wire              miss_req,      // Triggers walker execution on cache miss [cite: 1170]
    input  wire [VAW-13:0]   miss_vpn,      // Unresolved target Page Number [cite: 1171]
    input  wire [7:0]        miss_asid,     // System target context index [cite: 1172]
    input  wire [PAW-13:0]   satp_base_ppn, // Pointer base referencing root Page Table [cite: 1173]
    
    // External System Memory Interface [cite: 1174]
    output reg               mem_req,       // [cite: 1175]
    output reg  [PAW-1:0]    mem_addr,      // [cite: 1176]
    input  wire              mem_rdy,       // [cite: 1177]
    input  wire [31:0]       mem_rdata,     // [cite: 1178]
    input  wire              mem_err,       // [cite: 1179]
    
    // Internal Output Refill Signals [cite: 1180]
    output reg               rf_valid,      // [cite: 1181]
    output reg  [VAW-13:0]   rf_vpn,        // [cite: 1182]
    output reg  [7:0]        rf_asid,       // [cite: 1183]
    output reg  [PAW-13:0]   rf_ppn,        // [cite: 1184]
    output reg               rf_r, rf_w, rf_x, rf_u, rf_v, // [cite: 1185]
    output reg               bus_fault      // [cite: 1186]
);
    // Finite State Machine Assignments
    localparam S_IDLE  = 2'b00;
    localparam S_READ  = 2'b01;
    localparam S_OUT   = 2'b10;

    reg [1:0] state, next_state;

    // Direct linear page lookup pointer indexing [cite: 1190]
    wire [PAW-1:0] pte_addr = {satp_base_ppn, 12'b0} + {miss_vpn, 2'b00}; // [cite: 1190]

    // FSM State Register Block [cite: 1191]
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE; // [cite: 1192]
            mem_req <= 1'b0; // [cite: 1192]
            rf_valid <= 1'b0; // [cite: 1192]
            bus_fault <= 1'b0; // [cite: 1192]
        end else if (en) begin // [cite: 1193]
            state   <= next_state;
            
            // Default sequential clear routines [cite: 1194]
            rf_valid  <= 1'b0; // [cite: 1194]
            bus_fault <= 1'b0; // [cite: 1194]
            
            case (state)
                S_IDLE: begin
                    if (miss_req) begin
                        mem_req  <= 1'b1; // [cite: 1196]
                        mem_addr <= pte_addr; // [cite: 1196]
                    end
                end
                S_READ: begin
                    if (mem_rdy) begin
                        mem_req <= 1'b0; // [cite: 1198]
                        if (mem_err) begin
                            bus_fault <= 1'b1; // [cite: 1199]
                        end else begin
                            // Extract hardware attributes from specific bit boundaries [cite: 1201]
                            rf_vpn   <= miss_vpn; // [cite: 1202]
                            rf_asid  <= miss_asid; // [cite: 1202]
                            rf_ppn   <= mem_rdata[31:12]; // [cite: 1203]
                            rf_v     <= mem_rdata[11]; // [cite: 1204]
                            rf_r     <= mem_rdata[10]; // [cite: 1205]
                            rf_w     <= mem_rdata[9]; // [cite: 1206]
                            rf_x     <= mem_rdata[8]; // [cite: 1207]
                            rf_u     <= mem_rdata[7]; // [cite: 1208]
                            rf_valid <= 1'b1; // [cite: 1209]
                        end
                    end
                end
                S_OUT: begin
                    mem_req <= 1'b0;
                end
            endcase
        end
    end

    // FSM Next State Logic Block
    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE:  if (miss_req) next_state = S_READ; // [cite: 1196]
            S_READ:  if (mem_rdy)  next_state = mem_err ? S_IDLE : S_OUT; // [cite: 1197, 1199, 1209]
            S_OUT:   next_state = S_IDLE; // [cite: 1212]
            default: next_state = S_IDLE;
        endcase
    end
endmodule