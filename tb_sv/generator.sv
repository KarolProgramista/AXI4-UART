
/* verilator lint_off WIDTHTRUNC */
typedef class transaction;

class generator;
    mailbox #(transaction) gen2drv_mbx;

    function new(mailbox #(transaction) mbx);
        this.gen2drv_mbx = mbx;
    endfunction

    task run_random(int transaction_count=50);
        transaction tr;

        repeat (transaction_count) begin
            tr = new();

            if (!tr.randomize()) begin
                $fatal(1, "[%0t] [GENERATOR] Randomization failed!", $time);
            end

            tr.display("GEN-RAN");
            gen2drv_mbx.put(tr);
        end
    endtask
endclass
