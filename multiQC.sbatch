#!/usr/bin/env bash

#SBATCH --job-name=multiqc_report
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --time=01:00:00
#SBATCH --partition=short-cpu
#SBATCH --mail-type=END
#SBATCH --mail-user=tonsager@colostate.edu
#SBATCH --output=logs/multiqc-%j.txt
#SBATCH --error=logs/multiqc-%j.err

# ----------------------------------------
# 1. Activate conda environment with multiqc installed
# ----------------------------------------
eval "$(conda shell.bash hook)"
conda activate multiqc

# ----------------------------------------
# 2. Define input directories containing QC reports
#    You can adjust or add directories here as needed
# ----------------------------------------
FASTP_DIR=../03_output/01_fastp
HISAT2_DIR=../03_output/02_hisat2
CERE_COUNTS=../03_output/03_featureCounts/cerevisiae
POMBE_COUNTS=../03_output/03_featureCounts/pombe

# ----------------------------------------
# 3. Create output directories
# ----------------------------------------
REPORT_DIR=../03_output/multiqc_report
mkdir -p "$REPORT_DIR/cerevisiae"
mkdir -p "$REPORT_DIR/pombe"

# ----------------------------------------
# 4. Run MultiQC for cerevisiae
# ----------------------------------------
multiqc $FASTP_DIR $HISAT2_DIR $CERE_COUNTS -o "$REPORT_DIR/cerevisiae"

# ----------------------------------------
# 5. Run MultiQC for pombe
# ----------------------------------------
multiqc $FASTP_DIR $HISAT2_DIR $POMBE_COUNTS -o "$REPORT_DIR/pombe"

echo "MultiQC report generation complete."

