#!/bin/bash
#SBATCH -J proj_mpi
#SBATCH -A calmon_lab
#SBATCH -p sapphire
#SBATCH -t 0-01:00
#SBATCH -n 128
#SBATCH --mem-per-cpu=2G
#SBATCH -o logs/%x_%j.out
#SBATCH -e logs/%x_%j.err

# --- Project config + common preamble ---
[[ -f "$PROJ_HOME/configs/project.env" ]] && source "$PROJ_HOME/configs/project.env"
source "$PROJ_HOME/configs/job_preamble.sh"

# Load MPI toolchain AFTER the preamble (no purge here)
module load intel/21.2.0-fasrc01 openmpi/4.1.1-fasrc01

# Example: run an MPI binary (replace with your program)
srun -n "$SLURM_NTASKS" --mpi=pmix my_mpi_program --foo bar

