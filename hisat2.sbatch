#!/usr/bin/env bash

#SBATCH --job-name=hisat2
#SBATCH --nodes=1                        # Run on one node
#SBATCH --ntasks=1                       # Single process
#SBATCH --cpus-per-task=4                # Number of threads hisat2 will use
#SBATCH --time=08:00:00                  # Maximum runtime
#SBATCH --partition=day-long-cpu         # Queue/partition to use
#SBATCH --output=logs/hisat2-%j.txt     # Standard output log file
#SBATCH --error=logs/hisat2-%j.err      # Standard error log file

# ----------------------------------------
# 1. Activate conda environment with hisat2 installed
# ----------------------------------------
eval "$(conda shell.bash hook)"
conda activate hisat2

# ----------------------------------------
# 2. Check if sample list file is provided as argument
# ----------------------------------------
if [ -z "$1" ]; then
  echo "Usage: sbatch hisat2.sbatch sample_names.txt"
  exit 1
fi

# ----------------------------------------
# 3. Create output and log directories if they don't already exist
# ----------------------------------------
mkdir -p ../03_output/02_hisat2
mkdir -p logs

# ----------------------------------------
# 4. Loop through each sample name from the provided file
#    - Align single-end trimmed reads to combined genome index
#    - Input: ../03_output/01_fastp/{sample}_trim.fastq.gz
#    - Output SAM file: ../03_output/02_hisat2/{sample}.sam
#    - Use multiple threads specified by SLURM_CPUS_PER_TASK
#    - Suppress unaligned reads in output (--no-unal)
#    - Write alignment summary file: {sample}_summary.txt
# ----------------------------------------
while read -r sample; do
    echo "Processing sample: $sample"

    hisat2 \
        --very-sensitive \
	--summary-file ../03_output/02_hisat2/${sample}_summary.txt \
        --no-unal \
        -p $SLURM_CPUS_PER_TASK \
        -x ../cerePomGenome/cerePom \
        -U ../03_output/01_fastp/${sample}_trim.fastq.gz \
        -S ../03_output/02_hisat2/${sample}.sam

    echo "Completed sample: $sample"
done < "$1"

# ----------------------------------------
# 5. Print hisat2 version used
# ----------------------------------------
echo -e "\n>>> HISAT2 VERSION:"
hisat2 --version
