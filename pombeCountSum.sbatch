#!/usr/bin/env bash

POMBE_DIR="../03_output/03_featureCounts/pombe"
OUT_FILE="../03_output/03_featureCounts/pombe_total_counts.txt"

# Write header
echo -e "Sample\tTotal_pombe_counts" > "$OUT_FILE"

for f in "$POMBE_DIR"/*_s_pombe_counts.txt; do
    sample=$(basename "$f" _s_pombe_counts.txt)
    # Skip headers, skip Unassigned lines, sum the counts column
    total=$(awk 'NR>2 && $1 !~ /^Unassigned/ {sum += $7} END {print sum}' "$f")
    echo -e "${sample}\t${total}" >> "$OUT_FILE"
done

