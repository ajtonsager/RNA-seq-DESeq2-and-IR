#!/usr/bin/env bash

#SBATCH --job-name=spliced_count            # Job name
#SBATCH --nodes=1                           # Number of nodes
#SBATCH --ntasks=4                          # Number of tasks (cores)
#SBATCH --cpus-per-task=4                   # Threads per task
#SBATCH --mem=16G                           # Memory allocation (optional, but recommended)
#SBATCH --time=08:00:00                     # Max job time
#SBATCH --partition=day-long-cpu            # Queue/partition
#SBATCH --output=logs/spliced_count_%j.txt  # Standard output log
#SBATCH --error=logs/spliced_count_%j.err   # Standard error log

# ----------------------------
# 1. Paths to directories and files
# ----------------------------
BAM_DIR="../03_output/02_hisat2"                          # HISAT2 alignment BAM files
INTRON_GTF="../cerePomGenome/sacCer3_introns.gtf"         # Intron GTF for counting
OUT_DIR="../03_output/04_splicingCounts"                  # Output directory for counts
SCRIPT_PATH="./count_spliced_reads.py"                    # Python counting script

# ----------------------------
# 2. Check if sample names file was provided as argument
# ----------------------------
if [ -z "$1" ]; then
  echo "Usage: sbatch splicingCounts.sbatch sample_names.txt"
  exit 1
fi

# ----------------------------
# 3. Load conda environment helper
# ----------------------------
eval "$(conda shell.bash hook)"

# ----------------------------
# 4. Create output directory if it does not exist
# ----------------------------
mkdir -p "$OUT_DIR"
mkdir -p logs

# ----------------------------
# 5. Loop through sample names read from input file
# ----------------------------
while read -r SAMPLE_ID; do
    BAM_PATH="${BAM_DIR}/${SAMPLE_ID}.filtered.bam"            # Filtered BAM input
    SORTED_BAM="${BAM_DIR}/${SAMPLE_ID}.filtered.sorted.bam"  # Sorted BAM intermediate
    OUT_PATH="${OUT_DIR}/${SAMPLE_ID}_counts.tsv"             # Output counts file

    echo "Processing sample: $SAMPLE_ID"
    echo "Input BAM: $BAM_PATH"
    echo "Sorted BAM: $SORTED_BAM"
    echo "Output file: $OUT_PATH"

# ----------------------------
# 6. Activate samtools environment for sorting and indexing
# ----------------------------
    conda activate samtools

    # Sort BAM file by genomic coordinate (required for downstream analysis)
    samtools sort -@ $SLURM_CPUS_PER_TASK -o "$SORTED_BAM" "$BAM_PATH"

    # Index the sorted BAM file for rapid access
    samtools index "$SORTED_BAM"

# ----------------------------
# 7. Activate intronIR environment to run python counting script
# ----------------------------
    conda activate intronIR

    # Run the spliced/unspliced read counting python script
    python "$SCRIPT_PATH" --input "$SORTED_BAM" --intron_gtf "$INTRON_GTF" --output "$OUT_PATH"

done < "$1"

echo "All samples processed."

