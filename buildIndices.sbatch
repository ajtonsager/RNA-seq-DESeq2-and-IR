#!/usr/bin/env bash

#SBATCH --job-name=hisat2-build
#SBATCH --nodes=1
#SBATCH --ntasks=4
#SBATCH --partition=short-cpu
#SBATCH --time=02:00:00
#SBATCH --output=logs/log_hisat2-build_%J.txt
#SBATCH --error=logs/log_hisat2-build_%J.err

# Activate conda environment
eval "$(conda shell.bash hook)"
conda activate hisat2

# Build hisat2 index using combined fasta
hisat2-build -p ${SLURM_NTASKS} ../cerePomGenome/combined_cerePom.fa ../cerePomGenome/cerePom

# Check the build
echo -e "\n\nINDEX-BUILD: inspecting indexes:"
hisat2-inspect -s ../cerePomGenome/cerePom

# Capture version
echo -e "\n\nINDEX-BUILD: version:"
hisat2-build --version

