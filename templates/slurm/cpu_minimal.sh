#!/bin/bash
#SBATCH -J proj_cpu
#SBATCH -A calmon_lab
#SBATCH -p serial_requeue
#SBATCH -t 0-01:00
#SBATCH -c 2
#SBATCH --mem=4G
#SBATCH -o logs/%x_%j.out
#SBATCH -e logs/%x_%j.err

# --- Project config + common preamble ---
[[ -f "$PROJ_HOME/configs/project.env" ]] && source "$PROJ_HOME/configs/project.env"
source "$PROJ_HOME/configs/job_preamble.sh"

# --- Per-job dirs ---
export RUN_DIR="${RUN_ROOT}/${SLURM_JOB_ID}"
export OUT_DIR="${OUT_ROOT}/${SLURM_JOB_ID}"
mkdir -p "$RUN_DIR" "$OUT_DIR"

# Forward any trailing args passed to sbatch after '--'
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


