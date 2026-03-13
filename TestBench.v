module TestBench();
    reg clk;
    reg reset;

TopModule uut(
    .clk(clk),
    .reset(reset)
    );
    
always #5 clk = ~clk;
    
initial 
begin
    clk = 0;
    reset = 1;

    $display("---------------------------------------------------------");
    $display("STARTING RISC-V SIMULATION");
    $display("---------------------------------------------------------");
    
    #20;
    reset = 0;

    $monitor("Time:%4t | PC: %h | Instruction: %h | Rd: %0d | NextPC: %h", 
             $time, uut.PC, uut.instr, $signed(uut.reg_mux_out), uut.pc_mux_out);

    #200;

    $display("---------------------------------------------------------");
    $display("SIMULATION FINISHED");
    $display("---------------------------------------------------------");
    $finish;
end

endmodule