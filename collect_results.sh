echo "======================================================"
echo "          RTL TO GDSII - COMPLETE RESULTS"
echo "======================================================"

echo
echo "========== 1. SYNTHESIS RESULTS =========="
grep -Ein \
"Chip area|Number of cells|Number of wires|Number of wire bits|Number of processes|Number of memories|ERROR|WARNING|check" \
synthesis/tie_fix/synthesis_tie_fix.log | tail -60

echo
echo "========== 2. FLOORPLAN RESULTS =========="
grep -Ein \
"floorplan|die area|core area|utilization|instances|macros|pins|ERROR|WARNING" \
pnr/logs/floorplan_tie_fixed.log | tail -60

echo
echo "========== 3. PLACEMENT RESULTS =========="
grep -Ein \
"placement|placed|instances|utilization|density|overflow|wirelength|HPWL|ERROR|WARNING" \
pnr/logs/placement_tie_fixed.log | tail -80

echo
echo "========== 4. CLOCK TREE SYNTHESIS (CTS) =========="
grep -Ein \
"Clock net|sinks|buffers|buffer|clock tree|Path depth|Average sink wire length|Dummy loads|CTS COMPLETED|ERROR|WARNING" \
pnr/logs/cts_tie_fixed.log | tail -80

echo
echo "========== 5. GLOBAL ROUTING RESULTS =========="
grep -Ein \
"congestion|overflow|wirelength|vias|Total wire|Total vias|route|DRC|violation|ERROR|WARNING" \
pnr/logs/global_route_tie_fixed.log | tail -100

echo
echo "========== 6. DETAILED ROUTING RESULTS =========="
grep -Ein \
"violation|DRC|Metal spacing|Shorts|Total wire length|Total vias|optimization iteration|completed|ERROR|WARNING" \
pnr/logs/detailed_route_viafix.log | tail -120

echo
echo "========== 7. POST-ROUTE STA RESULTS =========="
grep -Ein \
"slack|setup|hold|WNS|TNS|period|frequency|delay|violat|ERROR|WARNING" \
pnr/logs/post_route_sta.log | tail -100

echo
echo "========== 8. PDN RESULTS =========="
grep -Ein \
"PDN|VDD|VSS|stripe|followpin|channel|ERROR|WARNING|completed" \
pnr/logs/pdn_final.log | tail -100

echo
echo "========== 9. GDS GENERATION RESULTS =========="
grep -Ein \
"RESULT|shapes|instances|placement mismatches|boundary differs|bbox|dbu|Invalid via name|Warning|Error" \
pnr/logs/def2gds.log | tail -100

echo
echo "========== 10. FINAL GDS FILE =========="
ls -lh pnr/results/rv32_npu_core.gds

echo
echo "========== 11. AVAILABLE DATABASES =========="
ls -lh pnr/results/*.odb

echo
echo "========== 12. AVAILABLE DEF FILES =========="
ls -lh pnr/results/*.def

echo
echo "========== 13. AVAILABLE ROUTING GUIDES =========="
ls -lh pnr/results/*.guide 2>/dev/null

echo
echo "======================================================"
echo "             REPORT COLLECTION FINISHED"
echo "======================================================"
