#================================================================
#        Búsqueda de archivos y configuración de biblioteca
#================================================================

set DESIGN "ALU_Top"
set PDK "gf180nm"

# Cambiar esta línea para cada síntesis:
# ff_125C_3v60
# ss_125C_3v00
# tt_025C_3v30
set CORNER "ss_125C_3v00"

set_app_var search_path "$search_path . ../rtl /srv/shared_directory/gf180mcuD/libs.ref/gf180mcu_fd_sc_mcu7t5v0/db"

# Biblioteca correspondiente al corner seleccionado
set_app_var target_library "gf180mcu_fd_sc_mcu7t5v0__${CORNER}.db"

set_app_var link_library "* $target_library"


#================================================================
#                    Lectura de archivos RTL
#================================================================

analyze -format sverilog ${DESIGN}.sv
elaborate ${DESIGN}
link


#================================================================
#                Configuración de restricciones
#================================================================

# Periodo solicitado inicialmente: 50 ns
set clk_val 60

create_clock -period $clk_val [get_ports clk]

set_clock_uncertainty -setup \
    [expr $clk_val*0.1] \
    [get_clocks clk]

set_clock_transition -max \
    [expr $clk_val*0.1] \
    [get_clocks clk]

set_clock_latency -source -max \
    [expr $clk_val*0.05] \
    [get_clocks clk]

set_clock_latency -max \
    [expr $clk_val*0.03] \
    [get_clocks clk]

set_input_delay -max \
    [expr $clk_val*0.05] \
    -clock clk \
    [remove_from_collection [all_inputs] clk]

set_input_delay -min \
    [expr $clk_val*0.01] \
    -clock clk \
    [remove_from_collection [all_inputs] clk]

set_output_delay -max \
    [expr $clk_val*0.05] \
    -clock clk \
    [all_outputs]

set_load -max \
    [expr {40.0 / 1000.0}] \
    [all_outputs]

set_input_transition -min \
    [expr $clk_val*0.01] \
    [all_inputs]

set_input_transition -max \
    [expr $clk_val*0.1] \
    [all_inputs]


#================================================================
#                     Reportes pre-compilación
#================================================================

file mkdir reports
file mkdir outputs

report_clock \
    > reports/report_clock_${CORNER}_${clk_val}ns.rpt

report_clock -skew \
    >> reports/report_clock_${CORNER}_${clk_val}ns.rpt

report_port -verbose \
    > reports/report_port_${CORNER}_${clk_val}ns.rpt
check_timing
check_design


#================================================================
#                           Síntesis
#================================================================

compile_ultra -no_autoungroup -incremental

optimize_netlist -area


#================================================================
#                    Reportes post-compilación
#================================================================

report_area \
    > reports/report_area_${CORNER}_${clk_val}ns.rpt

report_qor \
    > reports/report_qor_${CORNER}_${clk_val}ns.rpt

report_constraint -all_violators \
    > reports/report_constraints_${CORNER}_${clk_val}ns.rpt

report_timing -max_paths 10 \
    > reports/report_timing_${CORNER}_${clk_val}ns.rpt

report_power \
    > reports/report_power_${CORNER}_${clk_val}ns.rpt

#================================================================
#                       Guardar diseño
#================================================================

write_file -format verilog -hier \
    -out outputs/mapped_${DESIGN}_${CORNER}_${clk_val}ns.v

write_file -format ddc -hier \
    -out outputs/mapped_${DESIGN}_${CORNER}_${clk_val}ns.ddc

write_sdf -version 2.1 \
    ../constraints/mapped_${DESIGN}_${CORNER}_${clk_val}ns.sdf

write_sdc -version 2.2 \
    ../constraints/mapped_${DESIGN}_${CORNER}_${clk_val}ns.sdc

check_design

return