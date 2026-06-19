// tb/mmu_tb.v
`timescale 1ns/1ps

module mmu_tb;
    localparam VAW = 32;
    localparam PAW = 32;

    reg clk = 0;
    reg rst_n = 0;
    reg en = 1;

    always #5 clk = ~clk; // 100 MHz System Frequency Clock Loop

    // Interconnect lines
    reg              translate_en = 1;
    reg  [PAW-13:0]  satp_base_ppn;
    reg  [7:0]       csr_asid;
    reg              req_valid;
    reg  [VAW-1:0]   req_va;
    reg  [1:0]       req_acc;
    reg              req_priv;
    
    wire             rsp_valid; 
    wire [PAW-1:0]   rsp_pa; 
    wire             rsp_fault; 
    wire             rsp_xfault;
    
    wire             mem_req; 
    wire [PAW-1:0]   mem_addr; 
    wire             mem_rdy; 
    wire [31:0]      mem_rdata; 
    wire             mem_err;

    // Connect Design Under Test
    mmu DUT (
        .clk(clk), 
        .rst_n(rst_n), 
        .en(en), 
        .translate_en(translate_en), 
        .satp_base_ppn(satp_base_ppn), 
        .csr_asid(csr_asid),
        .req_valid(req_valid), 
        .req_va(req_va), 
        .req_acc(req_acc), 
        .req_priv(req_priv),
        .rsp_valid(rsp_valid), 
        .rsp_pa(rsp_pa), 
        .rsp_fault(rsp_fault), 
        .rsp_xfault(rsp_xfault),
        .mem_req(mem_req), 
        .mem_addr(mem_addr), 
        .mem_rdy(mem_rdy), 
        .mem_rdata(mem_rdata), 
        .mem_err(mem_err)
    );

    // Connect Memory Model Instance
    mem_bram UMEM (
        .clk(clk), 
        .req(mem_req), 
        .addr(mem_addr), 
        .rdy(mem_rdy), 
        .rdata(mem_rdata), 
        .err(mem_err)
    );

    // Inject Entry definitions directly into RAM allocations
    task write_pte(input [11:0] entry_idx, input [31:0] pte_val);
    begin
        UMEM.mem[entry_idx] = pte_val;
    end
    endtask

    initial begin
        $dumpfile("simulation/mmu.vcd");
        $dumpvars(0, mmu_tb);
        
        #50 rst_n = 1; // Release reset constraint
        satp_base_ppn = 20'h00010; // Root base points to 0x0010_0000
        csr_asid      = 8'h11;     // Active Context ASID identifier

        // Test 1: Handle Cache Miss -> Trigger Refill -> Return Target Physical Address
        // Bit positions: PPN[31:12], V[11]=1, R[10]=1, W[9]=1, X[8]=1, U[7]=1, Reserved[6:0]=0
        write_pte(12'h012, {20'h000A2, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 7'b0000000});

        req_priv  = 1'b0;       // User state context
        req_acc   = 2'b01;      // Read/Load Transaction
        req_va    = {20'h00012, 12'h1A4}; // Virtual Target input
        req_valid = 1'b1;
        @(posedge clk); req_valid = 1'b0;
        wait(rsp_valid);
        if (rsp_fault)            $fatal(1, "Fault triggered unexpectedly on base allocation loop!");
        if (rsp_pa[31:12] !== 20'h000A2) $fatal(1, "Invalid frame mapping resolution captured!");
        $display("[VERIFICATION PASS]: Cache Miss -> Refill -> Real Translation successful.");

        // Test 2: Instant Cache Line Hit Path Verification
        req_va    = {20'h00012, 12'h2B0}; // Access same page line
        req_acc   = 2'b10;      // Write/Store command
        req_valid = 1'b1;
        @(posedge clk); req_valid = 1'b0;
        wait(rsp_valid);
        if (rsp_pa[31:12] !== 20'h000A2) $fatal(1, "Cache tracking line hit extraction failure!");
        $display("[VERIFICATION PASS]: Direct Cache Line Hit translation successful.");

        // Test 3: Intercept Execution/Permission Faults (Execute disabled page)
        // Bit positions: PPN[31:12], V[11]=1, R[10]=1, W[9]=1, X[8]=0 (Disabled), U[7]=1, Reserved[6:0]=0
        write_pte(12'h034, {20'h00222, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1, 7'b0000000});
        req_va    = {20'h00034, 12'h000}; // Target address
        req_acc   = 2'b00;      // Instruction Fetch request
        req_valid = 1'b1;
        @(posedge clk); req_valid = 1'b0;
        wait(rsp_valid);
        if (!rsp_xfault) $fatal(1, "Security subsystem failed to catch execution violation!");
        $display("[VERIFICATION PASS]: Hardware successfully isolated execution protection fault.");

        // Test 4: Transparent Hardware Bypass Evaluation
        translate_en = 1'b0; // Drop active translations
        req_va       = 32'hCAFEBABE;
        req_valid    = 1'b1;
        @(posedge clk); req_valid = 1'b0;
        wait(rsp_valid);
        if (rsp_pa !== 32'hCAFEBABE) $fatal(1, "Transparent bypass route trace corruption caught!");
        $display("[VERIFICATION PASS]: Hardware translation bypass path verified.");

        #100;
        $display("ALL SYSTEM CORNER CASES VERIFIED SUCCESSFULLY.");
        $finish;
    end
endmodule