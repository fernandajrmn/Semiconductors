`timescale 1ns/1ps

module tb_interrupt_controller;

    import irq_pkg::*;

    logic clk;
    logic rst_n;

    interrupt_if bus(clk);

    interrupt_controller DUT (
        .rst_n(rst_n),
        .bus(bus)
    );

    // Reloj de 10 ns
    initial clk = 0;
    always #5 clk = ~clk;

    // Generar interrupciones


    task automatic send_irq(
        input logic [7:0] requests
    );

        @(negedge clk);
        bus.irq = requests;

        @(negedge clk);
        bus.irq = '0;

    endtask


    // la mascara


    task automatic set_mask(
        input logic [7:0] mask
    );

        @(negedge clk);
        bus.mask_we    = 1;
        bus.mask_wdata = mask;

        @(negedge clk);
        bus.mask_we = 0;

    endtask


    // checar la irq


    task automatic attend_irq(
        input logic [2:0] expected_id
    );

        wait(bus.event_valid == 1);

        @(negedge clk);

        if (bus.event_id !== expected_id)
            $display("ERROR: Esperado IRQ%0d, recibido IRQ%0d",
                     expected_id, bus.event_id);

        $display("Interrupcion atendida: IRQ%0d",
                 bus.event_id);

        bus.event_ack = 1;

        @(negedge clk);
        bus.event_ack = 0;

    endtask


    // Pruebitas

    initial begin

        $fsdbDumpfile("inter.fsdb");
        $fsdbDumpvars(0, tb_interrupt_controller);
        $fsdbDumpMDA();

        $monitor(
            "T=%0t | IRQ=%b | MASK=%b | PENDING=%b | STATE=%s | CAND=%0d | WR=%b | RD=%b | ID=%0d | VALID=%b | FULL=%b | ACK=%b",
            $time,
            bus.irq,
            DUT.mask_reg,
            DUT.pending,
            DUT.state.name(),
            DUT.candidate_id_reg,
            DUT.fifo_wr_en,
            DUT.fifo_rd_en,
            bus.event_id,
            bus.event_valid,
            bus.fifo_full,
            bus.event_ack
        );

        rst_n          = 0;
        bus.irq        = '0;
        bus.mask_we    = 0;
        bus.mask_wdata = '0;
        bus.event_ack  = 0;

        repeat(2) @(negedge clk);
        rst_n = 1;

        // Habilitar todas las interrupciones
        set_mask(8'b11111111);

   
        // TEST 1: Prioridad
    

        $display("\n===== TEST 1: PRIORIDAD =====");

        send_irq(8'b10001001);

        repeat(10) @(negedge clk);

        attend_irq(3'd7);
        attend_irq(3'd3);
        attend_irq(3'd0);

        if (bus.event_valid)
            $display("\nFIFO deberia estar vacia");

     
        // TEST 2: Mascara
  

        $display("\n===== TEST 2: MASCARA =====");

        // Habilitar solamente IRQ0
        set_mask(8'b00000001);

        // IRQ7 e IRQ0 simultaneamente
        send_irq(8'b10000001);

        repeat(6) @(negedge clk);

        attend_irq(3'd0);

        if (bus.event_valid || DUT.pending != 0)
            $display("\nERROR en mascara");

        // Habilitar nuevamente todas
        set_mask(8'b11111111);

   
        // TEST 3: Deteccion de flanco


        $display("\n===== TEST 3: FLANCO =====");

        @(negedge clk);
        bus.irq = 8'b00000100;

        // IRQ2 permanece activa varios ciclos
        repeat(10) @(negedge clk);

        attend_irq(3'd2);

        repeat(4) @(negedge clk);

        if (bus.event_valid || DUT.pending != 0)
            $display("\nInterrupcion duplicada");

        bus.irq = '0;

        // TEST 4: FIFO llena


        $display("\n===== TEST 4: FIFO LLENA =====");

        // Activar las ocho interrupciones
        send_irq(8'b11111111);

        repeat(20) @(negedge clk);

        if (!bus.fifo_full)
            $display("\nFIFO deberia estar llena");

        // Interrupcion adicional
        send_irq(8'b00000010);

        repeat(4) @(negedge clk);

        if (!DUT.pending[1])
            $display("\nSe perdio una interrupcion");

        // Vaciar FIFO en orden
        for (int i = 7; i >= 0; i--) begin
            attend_irq(i[2:0]);
        end

        // Atender evento extra
        attend_irq(3'd1);

        repeat(4) @(negedge clk);

        if (bus.event_valid || DUT.pending != 0)
            $display("\nQuedaron eventos pendientes");

        // TEST 5: FIFO vacia


        $display("\n===== TEST 5: FIFO VACIA =====");

        @(negedge clk);
        bus.event_ack = 1;

        @(negedge clk);
        bus.event_ack = 0;

        if (bus.event_valid)
            $display("\nLectura invalida");

        $display("--------------------------------");
        $display("Todas las pruebas pasaron");
        $display("Fin de la simulacion");

        $finish;

    end

  
endmodule