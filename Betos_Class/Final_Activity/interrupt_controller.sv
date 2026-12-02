module interrupt_controller (
    input logic rst_n,
    interrupt_if.controller bus
);

    import irq_pkg::*;

    // Registros de interrupciones
    logic [NUM_IRQS-1:0] mask_reg;
    logic [NUM_IRQS-1:0] irq_prev;
    logic [NUM_IRQS-1:0] pending;

    // Deteccion de flancos
    logic [NUM_IRQS-1:0] rising_edges;
    logic [NUM_IRQS-1:0] new_requests;
    logic [NUM_IRQS-1:0] clear_mask;

    // Codificador de prioridad
    logic [IRQ_WIDTH:0] candidate;
    logic [IRQ_WIDTH-1:0] candidate_id_reg;

    // FSM
    irq_state_t state;

    // Senales de la FIFO
    logic fifo_wr_en;
    logic fifo_rd_en;
    logic fifo_empty;
    logic fifo_full;

    // ===================================
    // Deteccion de flanco y mascara
    // ===================================

    assign rising_edges = bus.irq & ~irq_prev;

    assign new_requests = rising_edges & mask_reg;

    // ===================================
    // Codificador de prioridad
    // ===================================

    assign candidate = priority_encoder(pending);

    // ===================================
    // Control de la FIFO
    // ===================================

    assign fifo_wr_en =
        (state == WRITE_EVENT) && !fifo_full;

    assign fifo_rd_en =
        bus.event_ack && !fifo_empty;

    assign bus.event_valid = !fifo_empty;
    assign bus.fifo_full   = fifo_full;

    // Limpiar una interrupcion al almacenarla
    always_comb begin

        clear_mask = '0;

        if (fifo_wr_en)
            clear_mask[candidate_id_reg] = 1'b1;

    end

    // ===================================
    // Registros
    // ===================================

    always_ff @(posedge bus.clk or negedge rst_n) begin

        if (!rst_n) begin

            irq_prev <= '0;
            mask_reg <= '0;
            pending  <= '0;

        end else begin

            irq_prev <= bus.irq;

            // Mascara programable
            if (bus.mask_we)
                mask_reg <= bus.mask_wdata;

            // Guardar nuevas interrupciones
            // y eliminar las almacenadas
            pending <= (pending & ~clear_mask)
                       | new_requests;

        end

    end

    // ===================================
    // Maquina de estados
    // ===================================

    always_ff @(posedge bus.clk or negedge rst_n) begin

        if (!rst_n) begin

            state <= IDLE;
            candidate_id_reg <= '0;

        end else begin

            case (state)

                IDLE: begin

                    if (candidate[IRQ_WIDTH] &&
                        !fifo_full) begin

                        candidate_id_reg <=
                            candidate[IRQ_WIDTH-1:0];

                        state <= WRITE_EVENT;

                    end

                end

                WRITE_EVENT: begin

                    if (!fifo_full)
                        state <= IDLE;

                end

                default: state <= IDLE;

            endcase

        end

    end

    // ===================================
    // Instancia de la FIFO
    // ===================================

    sync_fifo #(
        .DATA_WIDTH(IRQ_WIDTH),
        .DEPTH(FIFO_DEPTH)
    ) fifo_inst (
        .clk(bus.clk),
        .rst_n(rst_n),

        .wr_en(fifo_wr_en),
        .rd_en(fifo_rd_en),

        .data_in(candidate_id_reg),
        .data_out(bus.event_id),

        .full(fifo_full),
        .empty(fifo_empty)
    );

endmodule