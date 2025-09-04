#!/bin/bash
#SBATCH -J proj_a100
#SBATCH -A calmon_lab
#SBATCH -p gpu
#SBATCH --gres=gpu:1
# If your site has a specific A100 gres name, you could use:
# SBATCH --gres=gpu:nvidia_a100-sxm4-80gb:1
#SBATCH -t 0-02:00
#SBATCH -c 8
#SBATCH --mem=24G
#SBATCH -o logs/%x_%j.out
#SBATCH -e logs/%x_%j.err

# --- Project config + common preamble ---
[[ -f "$PROJ_HOME/configs/project.env" ]] && source "$PROJ_HOME/configs/project.env"
source "$PROJ_HOME/configs/job_preamble.sh"

# Optional GPU info
nvidia-smi || true

# --- Per-job dirs ---
export RUN_DIR="${RUN_ROOT}/${SLURM_JOB_ID}"
export OUT_DIR="${OUT_ROOT}/${SLURM_JOB_ID}"
mkdir -p "$RUN_DIR" "$OUT_DIR"

# Forward args passed after '--'
EXTRA_ARGS=("$@")

# --- Launch ---
if [[ -n "${ENTRYPOINT_MODULE:-}" ]]; then
  python -m "$ENTRYPOINT_MODULE" \
    --data-root "$DATA_ROOT" \
    --out "$OUT_DIR" \
    --run-dir "$RUN_DIR" \
    "${EXTRA_ARGS[@]}"
else
  python "$ENTRYPOINT" \
    --data-root "$DATA_ROOT" \
    --out "$OUT_DIR" \
    --run-dir "$RUN_DIR" \
    "${EXTRA_ARGS[@]}"
fi

