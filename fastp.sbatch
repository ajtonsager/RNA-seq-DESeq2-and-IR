#!/usr/bin/env bash

#SBATCH --job-name=fastp_trim
#SBATCH --nodes=1
#SBATCH --ntasks=1                   # Run a single process
#SBATCH --cpus-per-task=4            # Number of threads fastp will use
#SBATCH --mem=8G                     # Memory allocation
#SBATCH --time=08:00:00              # Maximum runtime
#SBATCH --partition=day-long-cpu     # Queue/partition to use
#SBATCH --mail-type=END              # Send email when job ends
#SBATCH --mail-user=tonsager@colostate.edu
#SBATCH --output=logs/fastp-%j.txt  # Standard output log file
#SBATCH --error=logs/fastp-%j.err   # Standard error log file

# ----------------------------------------
# 1. Load the conda environment with fastp installed
# ----------------------------------------
eval "$(conda shell.bash hook)"
conda activate fastp

# ----------------------------------------
# 2. Check if sample list file is provided as argument
# ----------------------------------------
if [ -z "$1" ]; then
  echo "Usage: sbatch fastp.sbatch sample_names.txt"
  exit 1
fi

# ----------------------------------------
# 3. Create output and log directories if they don't already exist
# ----------------------------------------
mkdir -p ../03_output/01_fastp
mkdir -p logs

# ----------------------------------------
# 4. Loop through each sample name from the provided file
#    - Process single-end reads with fastp
#    - Input: ../01_input/{sample}.fq.gz
#    - Output trimmed FASTQ: ../03_output/01_fastp/{sample}_trim.fastq.gz
#    - Generate HTML and JSON reports for quality control
#    - Use specified number of threads from SLURM
#    - Enable polyG tail trimming (-g), polyX tail trimming (-x), and per read pruning (-p)
# ----------------------------------------
while read -r sample; do
    echo "Processing sample: $sample"

    fastp \
        -i ../01_input/${sample}.fastq \
        -o ../03_output/01_fastp/${sample}_trim.fastq.gz \
        -h ../03_output/01_fastp/${sample}_report.html \
        -j ../03_output/01_fastp/${sample}_report.json \
        --thread $SLURM_CPUS_PER_TASK \
        -g -x -p

    echo "Completed sample: $sample"
done < "$1"

# ----------------------------------------
# 5. (Optional) Run MultiQC to aggregate fastp reports into a single summary report
# ----------------------------------------
# conda activate multiqc
# multiqc ../03_output/01_fastp -o ../03_output/01_fastp/multiqc_report

