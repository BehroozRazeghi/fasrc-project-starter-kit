#!/usr/bin/env bash
# === Common Slurm job preamble for your projects ============================
# This file is sourced by every slurm/*.sh script to:
#   1) fail fast on errors,
#   2) ensure we’re running inside the project directory (for logs/ paths),
#   3) load the chosen Conda/Mamba module,
#   4) activate the correct conda env ($CONDA_ENV set by useproj),
#   5) set sane threading defaults for CPU ops inside GPU jobs.

# 1) Fail fast and surface subtle bugs:
#    -e  : exit on any non-zero command
#    -u  : error on undefined variables
#    -o pipefail : catch failures in pipelines like `a | b`
set -euo pipefail

# 2) Make sure project context exists and logs/ is present.
#    $PROJ_HOME is exported by `useproj`; the : ... construct errors if unset.
: "${PROJ_HOME:?Run: useproj <Name> first}"
cd "$PROJ_HOME"
mkdir -p logs

# 3) Load a Conda/Mamba module that provides `conda.sh` and/or `mamba`.
#    You can override the exact module in your shell with:
#      export CONDA_MODULE="Mambaforge/23.11.0-fasrc01"
module purge
module load "${CONDA_MODULE:-Mambaforge/23.11.0-fasrc01}"

# 4) Discover the base of the Conda/Mamba install and source conda.sh.
#    This is more robust than hardcoding a path under /n/sw/...
if command -v mamba >/dev/null 2>&1; then
  BASE="$(mamba info --base)"
else
  BASE="$(conda info --base)"
fi
# shellcheck disable=SC1091
source "$BASE/etc/profile.d/conda.sh"

# 5) Activate the project environment (set by `useproj` → $CONDA_ENV).
#    Prefer mamba if available; otherwise fall back to conda.
if command -v mamba >/dev/null 2>&1; then
  mamba activate "${CONDA_ENV:?Run: useproj <Name> first}"
else
  conda activate "${CONDA_ENV:?Run: useproj <Name> first}"
fi

# 6) Limit OpenMP threads to the CPU cores Slurm gave this task.
#    This avoids oversubscription when libs (MKL/OpenBLAS/NumPy) use OpenMP.
export OMP_NUM_THREADS=${SLURM_CPUS_PER_TASK:-1}

# --- Optional knobs (uncomment if you need them) ----------------------------
# Pin BLAS threads similarly (some stacks honor these):
# export MKL_NUM_THREADS=${OMP_NUM_THREADS}
# export OPENBLAS_NUM_THREADS=${OMP_NUM_THREADS}

# Make your repo importable if not using `pip install -e`:
# [[ -n "${REPO_DIR:-}" ]] && export PYTHONPATH="${REPO_DIR}:${PYTHONPATH:-}"

# If you store conda package cache on scratch to save home quota:
# export CONDA_ENVS_PATH="$HOME/.conda/envs"
# export CONDA_PKGS_DIRS="/n/netscratch/calmon_lab/Everyone/$USER/.conda/pkgs"

