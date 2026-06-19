// rtl/mmu.v
module mmu #(
    parameter VAW = 32,
    parameter PAW = 32,
    parameter ASIDW = 8,
    parameter SETS = 16,
    parameter WAYS = 4
)(
    input  wire              clk,
    input  wire              rst_n,
    input  wire              en,             
    
    // Control Registers
    input  wire              translate_en,   
    input  wire [PAW-13:0]   satp_base_ppn,  
    input  wire [ASIDW-1:0]  csr_asid,       
    
    // CPU Interface Port Links
    input  wire              req_valid,      
    input  wire [VAW-1:0]    req_va,         
    input  wire [1:0]        req_acc,        
    input  wire              req_priv,       
    output reg               rsp_valid,      
    output reg  [PAW-1:0]    rsp_pa,         
    output reg               rsp_fault,      
    output reg               rsp_xfault,     
    
    // Page Walker Memory Port Interface
    output wire              mem_req,        
    output wire [PAW-1:0]    mem_addr,       
    input  wire              mem_rdy,        
    input  wire [31:0]       mem_rdata,      
    input  wire              mem_err         
);
    // Split address bits
    wire [VAW-13:0] vpn = req_va[VAW-1:12]; 
    wire [11:0]     off = req_va[11:0];     

    // Intermediate interconnect signals
    wire tlb_hit; wire [PAW-13:0] tlb_ppn; wire pR, pW, pX, pU, pV; 
    reg  miss_req; 
    wire ptw_rf_valid; wire [VAW-13:0] ptw_rf_vpn; wire [ASIDW-1:0] ptw_rf_asid; 
    wire [PAW-13:0] ptw_rf_ppn; wire ptw_rf_r, ptw_rf_w, ptw_rf_x, ptw_rf_u, ptw_rf_v; wire ptw_bus_fault; 
    wire acc_if = (req_acc == 2'b00); 
    wire acc_ld = (req_acc == 2'b01); 
    wire acc_st = (req_acc == 2'b10); 
    wire allow, pf, xf; 

    // Instantiate Cache Unit
    tlb #(.VAW(VAW), .PAW(PAW), .ASIDW(ASIDW), .SETS(SETS), .WAYS(WAYS)) UTLB (
        .clk(clk), .rst_n(rst_n), .en(en), .vpn(vpn), .asid(csr_asid),
        .hit(tlb_hit), .ppn(tlb_ppn), .perm_r(pR), .perm_w(pW), .perm_x(pX), .perm_u(pU), .valid(pV),
        .refill(ptw_rf_valid), .rf_vpn(ptw_rf_vpn), .rf_asid(ptw_rf_asid), .rf_ppn(ptw_rf_ppn),
        .rf_r(ptw_rf_r), .rf_w(ptw_rf_w), .rf_x(ptw_rf_x), .rf_u(ptw_rf_u), .rf_v(ptw_rf_v) 
    );

    // Instantiate Hardware Walker
    ptw #(.VAW(VAW), .PAW(PAW)) UPTW (
        .clk(clk), .rst_n(rst_n), .en(en), .miss_req(miss_req), .miss_vpn(vpn), .miss_asid(csr_asid), .satp_base_ppn(satp_base_ppn),
        .mem_req(mem_req), .mem_addr(mem_addr), .mem_rdy(mem_rdy), .mem_rdata(mem_rdata), .mem_err(mem_err),
        .rf_valid(ptw_rf_valid), .rf_vpn(ptw_rf_vpn), .rf_asid(ptw_rf_asid), .rf_ppn(ptw_rf_ppn),
        .rf_r(ptw_rf_r), .rf_w(ptw_rf_w), .rf_x(ptw_rf_x), .rf_u(ptw_rf_u), .rf_v(ptw_rf_v), .bus_fault(ptw_bus_fault) 
    );

    // Instantiate Permission Checker
    perm_check UPM (
        .priv(req_priv), .acc_load(acc_ld), .acc_store(acc_st), .acc_ifetch(acc_if),
        .pV(pV), .pR(pR), .pW(pW), .pX(pX), .pU(pU), .allow(allow), .pfault(pf), .xfault(xf) 
    );

    // Controller Core State Parameters
    localparam S_IDLE   = 2'b00;
    localparam S_HIT    = 2'b01;
    localparam S_MISS   = 2'b10;
    localparam S_WAITRF = 2'b11;

    reg [1:0] state, next_state;

    // FSM Core Step Management Sequence
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S_IDLE; 
        else if (en)
            state <= next_state; 
    end

    // Combinational Output Router Logic Block
    always @(*) begin
        next_state = state;
        rsp_valid  = 1'b0; 
        rsp_pa     = { PAW{1'b0} }; 
        rsp_fault  = 1'b0; 
        rsp_xfault = 1'b0; 
        miss_req   = 1'b0; 

        if (!translate_en) begin 
            if (req_valid) begin
                rsp_valid = 1'b1; 
                rsp_pa    = req_va; 
            end
        end else begin
            case (state)
                S_IDLE: begin
                    if (req_valid)
                        next_state = tlb_hit ? S_HIT : S_MISS; 
                end
                S_HIT: begin
                    rsp_valid = 1'b1; 
                    if (allow) begin
                        rsp_pa = {tlb_ppn, off}; 
                    end else begin
                        rsp_fault  = pf; 
                        rsp_xfault = xf; 
                    end
                    next_state = S_IDLE; 
                end
                S_MISS: begin
                    miss_req   = 1'b1; 
                    next_state = S_WAITRF; 
                end
                S_WAITRF: begin
                    if (ptw_bus_fault) begin
                        rsp_valid = 1'b1; 
                        rsp_fault = 1'b1; 
                        next_state = S_IDLE; 
                    end else if (ptw_rf_valid) begin 
                        rsp_valid = 1'b1;
                        // Race-Condition Bypass: Safely evaluate permissions directly from the incoming 
                        // refill parameters instead of waiting for the unclocked combo logic loop to catch up
                        if (ptw_rf_v && ((~req_priv -> ptw_rf_u) || req_priv) && 
                            (!acc_ld || ptw_rf_r) && (!acc_st || ptw_rf_w) && (!acc_if || ptw_rf_x)) begin
                            rsp_pa = {ptw_rf_ppn, off}; 
                        end else begin
                            rsp_fault  = (!acc_ld || ptw_rf_r) && (!acc_st || ptw_rf_w) ? 1'b0 : 1'b1; 
                            rsp_xfault = (acc_if && !ptw_rf_x); 
                        end
                        next_state = S_IDLE; 
                    end
                end
            endcase
        end
    end
endmodule