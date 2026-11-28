`timescale 1ns/1ps

class Txn;
    logic              rst, en;
    logic signed [7:0] a, b;

    function void randomize_me();
        rst = ($urandom_range(0, 49) == 0);   // 2% reset
        en  = ($urandom_range(0, 9)  != 0);   // 90% en
        a   = pick();
        b   = pick();
    endfunction

    function logic signed [7:0] pick();
        case ($urandom_range(0, 9))
            0:       return -128;
            1:       return 0;
            2:       return 127;
            default: return $urandom;
        endcase
    endfunction

    function string show();
        return $sformatf("rst=%0d en=%0d a=%0d b=%0d", rst, en, a, b);
    endfunction
endclass

class Scoreboard;
    logic signed [31:0] expected;
    int errors, checks;

    function new();
        expected = 0; errors = 0; checks = 0;
    endfunction

    function void predict(Txn t);
      if (t.rst)
    expected = 0;
      else if (t.en)
    expected = expected + t.a * t.b;
    endfunction

    function void check(Txn t, logic signed [31:0] acc);
        checks = checks + 1;
        if (acc !== expected) begin
            errors = errors + 1;
            $error("%s : acc=%0d, expected=%0d", t.show(), acc, expected);
        end
    endfunction

    function void report();
        if (errors == 0) $display("PASS: %0d checks, all correct", checks);
        else             $display("FAILED: %0d of %0d checks wrong", errors, checks);
    endfunction
endclass

module tb_mac;
    logic clk = 0, rst = 1, en = 0;
    logic signed [7:0]  a = 0, b = 0;
    logic signed [31:0] acc;

    mac dut (.*);
    always #5 clk = ~clk;

    task automatic drive(Txn t);
        rst = t.rst; en = t.en; a = t.a; b = t.b;
        @(posedge clk); #1;
    endtask

    Txn        t;
    Scoreboard sb;

    initial begin
        sb = new();
        @(posedge clk); #1;       
        repeat (1000) begin
            t = new();            
            t.randomize_me();     
            drive(t);             
            sb.predict(t);        
            sb.check(t, acc);    
        end
        sb.report();
        $finish;
    end
endmodule
