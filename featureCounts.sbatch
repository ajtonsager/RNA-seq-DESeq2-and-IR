#!/usr/bin/env bash

#SBATCH --job-name=featureCounts_all          # Job name
#SBATCH --nodes=1                            # Number of nodes
#SBATCH --ntasks=4                           # Number of tasks (cores)
#SBATCH --cpus-per-task=4                    # Threads per task for featureCounts
#SBATCH --mem=16G                            # Memory allocation
#SBATCH --time=08:00:00                      # Max time for job
#SBATCH --partition=day-long-cpu             # Queue/partition
#SBATCH --output=logs/featureCounts_%j.txt   # Standard output log file
#SBATCH --error=logs/featureCounts_%j.err    # Standard error log file

# ----------------------------
# 1. Define paths to annotation GTFs and alignment directories
# ----------------------------
S_CERE_GTF="../cerePomGenome/sacCer3.ensGene.gtf"      # S. cerevisiae gene annotation
S_POMBE_GTF="../cerePomGenome/pombe.gtf"               # S. pombe spike-in gene annotation
ALIGN_DIR="../03_output/02_hisat2"                     # Directory with alignment BAM files
COUNTS_DIR="../03_output/03_featureCounts"             # Directory to save featureCounts outputs

# ----------------------------
# 2. Check that sample list file is provided as first argument
# ----------------------------
if [ -z "$1" ]; then
  echo "Usage: sbatch featureCounts.sbatch sample_names.txt"
  exit 1
fi

# ----------------------------
# 3. Activate conda environment helper function
# ----------------------------
eval "$(conda shell.bash hook)"

# ----------------------------
# 4. Create output directories if they don’t exist
# ----------------------------
mkdir -p "$COUNTS_DIR/cerevisiae"
mkdir -p "$COUNTS_DIR/pombe"
mkdir -p logs

# ----------------------------
# 5. Loop through each sample listed in the provided sample names file
# ----------------------------
while read -r sample; do
    echo -e "\n>>> Processing sample: $sample"

    SAM="${ALIGN_DIR}/${sample}.sam"                       # HISAT2 output
    SORTED_BAM="${ALIGN_DIR}/${sample}.bam"                # Sorted BAM
    FILTERED_BAM="${ALIGN_DIR}/${sample}.filtered.bam"     # Filtered BAM for mapped reads

# ----------------------------
# 6. Convert SAM → sorted BAM and filter mapped reads
# ----------------------------
    echo "  [samtools] Converting SAM to sorted BAM..."
    conda activate samtools
    samtools sort -@ $SLURM_CPUS_PER_TASK -o "$SORTED_BAM" "$SAM"

    echo "  [samtools] Filtering mapped reads..."
    # For single-end: -F 4 excludes unmapped reads
    samtools view -b -F 4 "$SORTED_BAM" > "$FILTERED_BAM"

# ----------------------------
# 7. Count features for S. cerevisiae
# ----------------------------
    conda activate subread
    featureCounts \
        -T $SLURM_CPUS_PER_TASK \
        -a "$S_CERE_GTF" \
        -o "${COUNTS_DIR}/cerevisiae/${sample}_s_cere_counts.txt" \
        -g gene_id \
        -t exon \
	-M --fraction \
        "$FILTERED_BAM"

# ----------------------------
# 8. Count features for S. pombe spike-in
# ----------------------------
    featureCounts \
        -T $SLURM_CPUS_PER_TASK \
        -a "$S_POMBE_GTF" \
        -o "${COUNTS_DIR}/pombe/${sample}_s_pombe_counts.txt" \
        -g gene_id \
        -t gene \
        "$FILTERED_BAM"

    echo "Completed sample: $sample"

done < "$1"

# ----------------------------
# 9. Display featureCounts version to log for reproducibility
# ----------------------------
conda activate subread
featureCounts -v

