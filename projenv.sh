#!/usr/bin/env bash
# Harvard FAS RC — project helper
# Add to ~/.bashrc:
#   source ~/fasrc-project-starter-kit/projenv.sh
#
# Commands:
#   useproj [-C] <ProjectName>    # set vars, create skeleton, optional auto-cd
#   sbenv                         # load mambaforge and activate $CONDA_ENV
#   cdproj                        # cd to $PROJ_HOME
#   workon <ProjectName>          # one-shot: useproj + sbenv + cdproj
#   sbcpu / sbgpu                 # submit default CPU/GPU scripts for current project
#
# Notes:
#   - We keep source code under $HOME/projects/<Project> and use netscratch for I/O.
#   - Slurm does NOT expand env vars in #SBATCH lines reliably; templates default to -A calmon_lab.
#     Change that line if your account differs.


# set in execute mode, not when sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  set -o errexit -o pipefail
fi


export LAB_ACCOUNT="${LAB_ACCOUNT:-calmon_lab}"
export NSROOT="${NSROOT:-/n/netscratch/${LAB_ACCOUNT}/Everyone/${USER}}"
export LAB_DATASETS="/n/netscratch/${LAB_ACCOUNT}/Lab/datasets"

# Optional mapping override: Project -> conda env (will be forced to *_env)
declare -A _ENV_MAP=(
  ["Project1"]="project1_env"
  ["Project2"]="project2_env"
)

_sanitize_env_name () {
  local raw="$1"
  local base="$(echo "${raw// /}" | tr '[:upper:]' '[:lower:]')"
  if [[ "$base" != *_env ]]; then
    echo "${base}_env"
  else
    echo "$base"
  fi
}

_useproj_materialize_dirs () {
  mkdir -p "$NSROOT" "$PROJ_SCRATCH"
  mkdir -p "$PROJ_HOME"/{repos,src,configs,slurm,env,logs} \
           "$PROJ_SCRATCH"/{datasets,outputs,runs,checkpoints,tmp}
}

useproj () {
  local auto_cd=0
  if [[ "${1:-}" == "-C" ]]; then
    auto_cd=1
    shift
  fi
  if [[ -z "${1:-}" ]]; then
    echo "Usage: useproj [-C] <ProjectName>"
    return 2
  fi
  export PROJ="$1"
  local env="${_ENV_MAP[$PROJ]:-$(_sanitize_env_name "$PROJ")}"
  export CONDA_ENV="$env"
  export PROJ_HOME="$HOME/projects/$PROJ"
  export PROJ_SCRATCH="$NSROOT/$PROJ"
  export DATA_ROOT="$PROJ_SCRATCH/datasets"
  export RUN_ROOT="$PROJ_SCRATCH/runs"
  export OUT_ROOT="$PROJ_SCRATCH/outputs"
  export CKPT_ROOT="$PROJ_SCRATCH/checkpoints"
  export LOG_ROOT="$PROJ_HOME/logs"
  export ENTRYPOINT="$PROJ_HOME/src/train.py"

  _useproj_materialize_dirs

  echo "[useproj] Project : $PROJ"
  echo "[useproj] Home    : $PROJ_HOME"
  echo "[useproj] Scratch : $PROJ_SCRATCH"
  echo "[useproj] Conda   : $CONDA_ENV"
  echo "[useproj] Entry   : $ENTRYPOINT"
  echo "[useproj] DATA    : $DATA_ROOT"
  echo "[useproj] RUN     : $RUN_ROOT"
  echo "[useproj] OUT     : $OUT_ROOT"
  echo "[useproj] CKPT    : $CKPT_ROOT"


  if [[ $auto_cd -eq 1 ]]; then
    cdproj
  fi
}

sbenv () {
  module purge
  module load "${CONDA_MODULE:-Mambaforge/23.11.0-fasrc01}"

  # Initialize conda/mamba into this non-interactive shell
  if command -v conda >/dev/null 2>&1; then
    # Conda provides an official shell hook
    eval "$(conda shell.bash hook)" || {
      # Fallback to conda.sh if hook fails
      BASE="$(dirname "$(dirname "$(command -v conda)")")"
      if [[ -f "$BASE/etc/profile.d/conda.sh" ]]; then
        # shellcheck disable=SC1091
        source "$BASE/etc/profile.d/conda.sh"
      else
        echo "[sbenv] Cannot initialize conda."
        return 1
      fi
    }
    conda activate "${CONDA_ENV:?Run: useproj <Name> first}" || {
      echo "[sbenv] env $CONDA_ENV not found"; return 1; }
  elif command -v mamba >/dev/null 2>&1; then
    # Try mamba's shell hook first (works even if conda.sh is not present)
    if mamba shell hook -s bash >/dev/null 2>&1; then
      eval "$(mamba shell hook -s bash)"
    elif mamba shell.bash hook >/dev/null 2>&1; then
      eval "$(mamba shell.bash hook)"
    else
      # Fallback: try conda.sh co-located with mamba
      BASE="$(dirname "$(dirname "$(command -v mamba)")")"
      if [[ -f "$BASE/etc/profile.d/conda.sh" ]]; then
        # shellcheck disable=SC1091
        source "$BASE/etc/profile.d/conda.sh"
      else
        echo "[sbenv] Cannot initialize mamba/conda."
        return 1
      fi
    fi
    mamba activate "${CONDA_ENV:?Run: useproj <Name> first}" || {
      echo "[sbenv] env $CONDA_ENV not found"; return 1; }
  else
    echo "[sbenv] Neither conda nor mamba on PATH after module load."
    return 1
  fi

  echo "[sbenv] Activated: $CONDA_ENV"
}



cdproj () {
  [[ -z "${PROJ_HOME:-}" ]] && { echo "Run: useproj <Name> first."; return 2; }
  cd "$PROJ_HOME" || { echo "[cdproj] cannot cd to $PROJ_HOME"; return 2; }
  echo "[cdproj] Now in $PROJ_HOME"
}

workon () {
  if [[ -z "${1:-}" ]]; then
    echo "Usage: workon <ProjectName>"
    return 2
  fi
  useproj -C "$1"
  sbenv
}

sbgpu () {
  [[ -z "${PROJ_HOME:-}" ]] && { echo "Run: useproj <Name> first."; return 2; }
  local f="$PROJ_HOME/slurm/gpu_a100_train.sh"
  [[ -f "$f" ]] || { echo "[sbgpu] Missing $f"; return 2; }
  command -v sbatch >/dev/null || { echo "[sbgpu] sbatch not found"; return 2; }
  sbatch "$f"
}


sbcpu () {
  [[ -z "${PROJ_HOME:-}" ]] && { echo "Run: useproj <Name> first."; return 2; }
  local f="$PROJ_HOME/slurm/cpu_minimal.sh"
  [[ -f "$f" ]] || { echo "[sbcpu] Missing $f"; return 2; }
  command -v sbatch >/dev/null || { echo "[sbcpu] sbatch not found"; return 2; }
  sbatch "$f"
}
