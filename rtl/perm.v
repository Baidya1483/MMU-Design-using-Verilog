// rtl/perm.v
module perm_check(
    input  wire priv,            // Operating execution mode: 0 = User, 1 = Supervisor
    input  wire acc_load,        // Read memory execution trigger
    input  wire acc_store,       // Write memory execution trigger
    input  wire acc_ifetch,      // Instruction Fetch execution trigger
    input  wire pV, pR, pW, pX, pU, // Target Page Entry property inputs
    output wire allow,           // True if transaction matches target constraints
    output wire pfault,          // Standard Read/Write Access Protection Fault
    output wire xfault           // Instruction Execution Space Protection Fault
);
    wire user_ok = (~priv) ? (pU == 1'b1) : 1'b1; 
    
    wire r_ok = acc_load   ? (pR & user_ok) : 1'b1; 
    wire w_ok = acc_store  ? (pW & user_ok) : 1'b1; 
    wire x_ok = acc_ifetch ? (pX & user_ok) : 1'b1; 

    assign allow  = pV & r_ok & w_ok & x_ok; 
    assign pfault = pV & user_ok & ((acc_load & ~pR) | (acc_store & ~pW)); 
    assign xfault = pV & user_ok & (acc_ifetch & ~pX); 
endmodule