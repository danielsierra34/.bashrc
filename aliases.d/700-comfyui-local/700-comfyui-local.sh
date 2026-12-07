##########################################################################################
# COMFYUI LOCAL (WSL)
#
# Helpers para instalar y ejecutar ComfyUI localmente en WSL. Este modulo es distinto
# de aliases.d/226-comfyui-mcp, que configura Comfy Cloud como MCP remoto.
##########################################################################################

_comfyui_local_root() {
  printf '%s' "${COMFYUI_LOCAL_ROOT:-$HOME/ComfyUI}"
}

_comfyui_local_port() {
  printf '%s' "${COMFYUI_LOCAL_PORT:-8188}"
}

_comfyui_local_venv() {
  printf '%s/.venv' "$(_comfyui_local_root)"
}

_comfyui_local_require_command() {
  local command_name="$1"
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "❌ Falta '$command_name' en PATH."
    return 1
  fi
}

_comfyui_local_torch_has_gpu() {
  "$1" -c 'import sys, torch; sys.exit(not (torch.cuda.is_available() or torch.xpu.is_available()))' >/dev/null 2>&1
}

comfyui_local_help() {
  cat <<'EOF'
ComfyUI local para WSL

Variables opcionales:
  COMFYUI_LOCAL_ROOT=~/ComfyUI
  COMFYUI_LOCAL_PORT=8188

Comandos:
  comfyui_local_check       Diagnostica Python, GPU, instalación y servidor.
  comfyui_local_install     Clona ComfyUI y crea su entorno virtual.
  comfyui_local_install --with-extension
                             Instala ComfyUI y la extensión CodeComfy juntos.
  comfyui_local_modelos     Muestra modelos recomendados para ComfyUI.
  comfyui_local_pull        Descarga modelos compatibles con Hugging Face.
  comfyui_local_pull wan21  Descarga los tres modelos de Wan 2.1 para texto a video.
  comfyui_local_run [--background|-d]
                             Inicia ComfyUI con GPU si PyTorch la detecta, o por CPU.
  comfyui_local_open        Abre la interfaz desde Windows/WSL.
  comfyui_local_extension_install [panel]
                             Instala CodeComfy en VS Code; con panel instala
                             el panel embebido Code ComfyUI.

Ejemplo:
  comfyui_local_install
  comfyui_local_modelos
  comfyui_local_pull
  comfyui_local_run --background

Nota: los modelos visuales no se descargan con `ollama pull`. ComfyUI usa
checkpoints y componentes de Hugging Face dentro de su carpeta models/.
EOF
}

comfyui_local_check() {
  local root venv port missing=0
  root="$(_comfyui_local_root)"
  venv="$(_comfyui_local_venv)"
  port="$(_comfyui_local_port)"

  echo "🧩 ComfyUI local"
  echo "   Ruta: $root"
  echo "   Puerto: $port"
  echo

  for command_name in python3 git curl; do
    if command -v "$command_name" >/dev/null 2>&1; then
      printf '  ✅ %s\n' "$command_name"
    else
      printf '  ❌ %s\n' "$command_name"
      missing=1
    fi
  done

  if [[ -d "$root/.git" ]]; then
    echo "  ✅ ComfyUI clonado"
  elif [[ -d "$root" ]]; then
    echo "  ⚠️  Existe $root, pero no parece un clon Git de ComfyUI"
  else
    echo "  ⚠️  ComfyUI todavía no está instalado"
  fi

  if [[ -x "$venv/bin/python" ]]; then
    echo "  ✅ Entorno virtual: $venv"
  else
    echo "  ⚠️  Falta el entorno virtual: $venv"
  fi

  if [[ -x "$venv/bin/python" ]]; then
    if _comfyui_local_torch_has_gpu "$venv/bin/python"; then
      echo "  ? PyTorch detecta aceleraci?n CUDA, ROCm o Intel XPU"
    else
      echo "  ??  PyTorch no detecta aceleraci?n CUDA, ROCm ni Intel XPU; el lanzador usar? CPU"
    fi
  fi

  if command -v curl >/dev/null 2>&1 && curl -fsS --max-time 2 "http://127.0.0.1:${port}/system_stats" >/dev/null 2>&1; then
    echo "  ✅ Servidor responde en http://127.0.0.1:${port}"
  else
    echo "  ℹ️  Servidor no está ejecutándose en http://127.0.0.1:${port}"
  fi

  return "$missing"
}

comfyui_local_install() {
  local root venv python_venv_package python_version with_extension=0
  root="$(_comfyui_local_root)"
  venv="$(_comfyui_local_venv)"

  case "${1:-}" in
    --with-extension|--vscode)
      with_extension=1
      ;;
    '')
      ;;
    *)
      echo "❌ Opción desconocida: $1"
      echo "   Usa 'comfyui_local_install' o 'comfyui_local_install --with-extension'."
      return 1
      ;;
  esac

  _comfyui_local_require_command python3 || return 1
  _comfyui_local_require_command git || return 1

  if [[ -e "$root" && ! -d "$root/.git" ]]; then
    echo "❌ La ruta existe y no es un clon Git: $root"
    echo "   Define COMFYUI_LOCAL_ROOT con otra ruta o revisa ese directorio manualmente."
    return 1
  fi

  if [[ ! -d "$root/.git" ]]; then
    echo "⬇️  Clonando ComfyUI en $root"
    git clone --depth 1 https://github.com/comfy-org/ComfyUI.git "$root" || return 1
  else
    echo "✅ ComfyUI ya está clonado en $root"
  fi

  if [[ ! -x "$venv/bin/python" || ! -x "$venv/bin/pip" ]]; then
    if [[ -d "$venv" ]]; then
      echo "⚠️  El entorno virtual existe, pero está incompleto; se regenerará: $venv"
      python3 -m venv --clear "$venv" || {
        python_version="$(python3 --version 2>/dev/null | awk '{print $2}')"
        python_venv_package="python3-venv"
        if [[ "$python_version" =~ ^[0-9]+\.[0-9]+ ]]; then
          python_venv_package="python${BASH_REMATCH[0]}-venv"
        fi
        echo "❌ No se pudo regenerar el entorno virtual. Instala:"
        echo "   sudo apt update && sudo apt install -y $python_venv_package"
        return 1
      }
    else
      echo "🐍 Creando entorno virtual"
      python3 -m venv "$venv" || {
        python_version="$(python3 --version 2>/dev/null | awk '{print $2}')"
        python_venv_package="python3-venv"
        if [[ "$python_version" =~ ^[0-9]+\.[0-9]+ ]]; then
          python_venv_package="python${BASH_REMATCH[0]}-venv"
        fi
        echo "❌ No se pudo crear el entorno virtual. En Debian instala:"
        echo "   sudo apt update && sudo apt install -y $python_venv_package"
        return 1
      }
    fi
  fi

  if ! "$venv/bin/python" -m pip --version >/dev/null 2>&1; then
    echo "🧰 Restaurando pip dentro del entorno virtual"
    "$venv/bin/python" -m ensurepip --upgrade || {
      echo "❌ No se pudo restaurar pip en $venv"
      echo "   Verifica que esté instalado el paquete python3.13-venv."
      return 1
    }
  fi

  echo "📦 Instalando dependencias de ComfyUI"
  "$venv/bin/python" -m pip install --upgrade pip || return 1
  "$venv/bin/pip" install -r "$root/requirements.txt" || return 1

  echo "✅ ComfyUI local quedó instalado en $root"
  echo "ℹ️  Ejecuta 'comfyui_local_check' para revisar GPU y servidor."
  echo "ℹ️  Ejecuta 'comfyui_local_modelos' para ver el catálogo visual."

  if (( with_extension )); then
    echo ""
    comfyui_local_extension_install || return 1
  fi
}

_comfyui_local_model_repo() {
  case "$1" in
    sdxl)
      printf '%s' 'stabilityai/stable-diffusion-xl-base-1.0|sd_xl_base_1.0.safetensors|SDXL 1.0|checkpoint único; buena compatibilidad'
      ;;
    sdxl-turbo)
      printf '%s' 'stabilityai/sdxl-turbo|sd_xl_turbo_1.0.safetensors|SDXL Turbo|rápido; menor calidad que SDXL normal'
      ;;
    sd15)
      printf '%s' 'runwayml/stable-diffusion-v1-5|v1-5-pruned-emaonly.safetensors|Stable Diffusion 1.5|opción liviana para CPU/GPU modesta'
      ;;
    flux-schnell)
      printf '%s' 'black-forest-labs/FLUX.1-schnell|||requiere flujo de componentes; usar ComfyUI Manager'
      ;;
    *)
      return 1
      ;;
  esac
}

comfyui_local_modelos() {
  cat <<'EOF'
🖼️ Modelos recomendados para ComfyUI local

  [1] sdxl         — SDXL 1.0; compatible y buen punto de partida.
  [2] sdxl-turbo   — SDXL Turbo; genera rápido con pocos pasos.
  [3] sd15         — Stable Diffusion 1.5; menor consumo, menor calidad.
  [4] flux-schnell  — FLUX.1-schnell; mejor seguimiento de prompts, más pesado.
  [5] wan21        — Wan 2.1 1.3B para texto a video.

Los checkpoints individuales se guardan en:
EOF
  printf '  %s/models/checkpoints\n' "$(_comfyui_local_root)"
  cat <<'EOF'

Para descargar uno, ejecuta `comfyui_local_pull` y selecciona el número.
FLUX.1-schnell requiere componentes adicionales; se recomienda descargarlo
desde ComfyUI Manager en vez de tratarlo como un checkpoint único.
Wan 2.1 guarda sus tres archivos en diffusion_models, text_encoders y vae.
EOF
}

_comfyui_local_hf_command() {
  local root venv
  root="$(_comfyui_local_root)"
  venv="$(_comfyui_local_venv)"

  if command -v hf >/dev/null 2>&1; then
    command -v hf
    return 0
  fi
  if [[ -x "$venv/bin/hf" ]]; then
    printf '%s' "$venv/bin/hf"
    return 0
  fi
  if [[ ! -x "$venv/bin/python" ]]; then
    echo "❌ Primero ejecuta comfyui_local_install para crear el entorno virtual." >&2
    return 1
  fi

  echo "📦 Instalando Hugging Face Hub CLI en el entorno de ComfyUI..." >&2
  "$venv/bin/python" -m pip install --upgrade 'huggingface_hub[cli]' >&2 || return 1
  [[ -x "$venv/bin/hf" ]] || return 1
  printf '%s' "$venv/bin/hf"
}

_comfyui_local_pull_wan21() (
  local root="$1" component target
  local base_url="https://huggingface.co/Comfy-Org/Wan-2.1/resolve/main/split_files"
  local -a components=(
    diffusion_models/wan2.1_t2v_1.3B_fp16.safetensors
    text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors
    vae/wan_2.1_vae.safetensors
  )

  _comfyui_local_require_command curl || return 1
  _comfyui_local_require_command flock || return 1
  mkdir -p -- "$root" || return 1
  exec 9>"$root/.comfyui-wan21-download.lock" || return 1
  flock 9 || return 1

  for component in "${components[@]}"; do
    target="$root/models/$component"
    if [[ -s "$target" ]]; then
      printf 'Ya disponible: %s\n' "$target"
      continue
    fi

    mkdir -p -- "${target%/*}" || return 1
    printf 'Descargando %s\n' "$component"
    curl --fail --location --retry 3 --continue-at - \
      --output "$target.part" "$base_url/$component" || {
      printf 'Descarga interrumpida. Reintenta con comfyui_local_pull wan21.\n' >&2
      return 1
    }
    mv -- "$target.part" "$target" || return 1
  done
)

comfyui_local_pull() {
  local root choice model_key record repo file label notes hf_cmd destination
  root="$(_comfyui_local_root)"
  model_key="${1:-}"

  if [[ -z "$model_key" ]]; then
    comfyui_local_modelos
    echo
    read -r -p "👉 Selecciona un modelo (1-5) o Enter para cancelar: " choice
    case "$choice" in
      1) model_key=sdxl ;;
      2) model_key=sdxl-turbo ;;
      3) model_key=sd15 ;;
      4) model_key=flux-schnell ;;
      5) model_key=wan21 ;;
      '') echo "ℹ️  Cancelado."; return 0 ;;
      *) echo "❌ Selección inválida."; return 1 ;;
    esac
  fi

  if [[ "$model_key" == "wan21" ]]; then
    _comfyui_local_pull_wan21 "$root"
    return
  fi

  if [[ "$model_key" == "flux-schnell" ]]; then
    echo "ℹ️  FLUX.1-schnell no es un checkpoint único para este flujo."
    echo "   Instálalo desde ComfyUI Manager para obtener diffusion model, VAE y text encoders."
    return 2
  fi

  record="$(_comfyui_local_model_repo "$model_key")" || {
    echo "❌ Modelo desconocido: $model_key"
    return 1
  }

  IFS='|' read -r repo file label notes <<<"$record"
  destination="$root/models/checkpoints"
  mkdir -p "$destination" || return 1
  hf_cmd="$(_comfyui_local_hf_command)" || return 1

  echo "⬇️  Descargando $label"
  echo "   Repositorio: $repo"
  echo "   Archivo: $file"
  echo "   Destino: $destination"
  "$hf_cmd" download "$repo" "$file" --local-dir "$destination" || {
    echo "❌ No se pudo descargar $label."
    echo "   Si el repositorio requiere acceso, ejecuta: $hf_cmd auth login"
    return 1
  }

  echo "✅ Modelo disponible para ComfyUI: $destination/$file"
}

comfyui_local_run() {
  local root venv port background=0
  local -a device_args=()
  root="$(_comfyui_local_root)"
  venv="$(_comfyui_local_venv)"
  port="$(_comfyui_local_port)"

  if [[ "${1:-}" == "--background" || "${1:-}" == "-d" ]]; then
    background=1
  fi

  if [[ ! -x "$venv/bin/python" || ! -f "$root/main.py" ]]; then
    echo "❌ ComfyUI no está instalado. Ejecuta: comfyui_local_install"
    return 1
  fi

  if curl -fsS --max-time 2 "http://127.0.0.1:${port}/system_stats" >/dev/null 2>&1; then
    echo "✅ ComfyUI ya está ejecutándose en http://127.0.0.1:${port}"
    return 0
  fi

  echo "🚀 Iniciando ComfyUI en http://127.0.0.1:${port}"
  if ! _comfyui_local_torch_has_gpu "$venv/bin/python"; then
    device_args=(--cpu)
    echo "PyTorch no detecta una GPU compatible. ComfyUI usará CPU."
  fi
  if (( background )); then
    nohup "$venv/bin/python" "$root/main.py" --listen 0.0.0.0 --port "$port" "${device_args[@]}" >"$root/comfyui.log" 2>&1 &
    echo $! >"$root/comfyui.pid"
    echo "✅ Proceso en segundo plano: $(cat "$root/comfyui.pid")"
    echo "   Logs: $root/comfyui.log"
  else
    "$venv/bin/python" "$root/main.py" --listen 0.0.0.0 --port "$port" "${device_args[@]}"
  fi
}

comfyui_local_open() {
  local url="http://127.0.0.1:$(_comfyui_local_port)"
  echo "🌐 ComfyUI: $url"
  if command -v explorer.exe >/dev/null 2>&1; then
    explorer.exe "$url" >/dev/null 2>&1 &
  elif command -v xdg-open >/dev/null 2>&1; then
    xdg-open "$url" >/dev/null 2>&1 &
  else
    echo "ℹ️  Abre manualmente esa URL en tu navegador."
  fi
}

comfyui_local_extension_install() {
  local code_cmd="" extension_id mode="${1:-generation}"

  if command -v code >/dev/null 2>&1; then
    code_cmd="code"
  elif command -v code.exe >/dev/null 2>&1; then
    code_cmd="code.exe"
  else
    echo "❌ No encuentro 'code' ni 'code.exe' en PATH."
    echo "   Instala la extensión desde VS Code: Ctrl+Shift+X."
    return 1
  fi

  case "$mode" in
    generation|generate)
      extension_id="mcp-tool-shop.codecomfy-vscode"
      echo "🧩 Instalando CodeComfy para generar imágenes desde VS Code..."
      ;;
    panel)
      extension_id="piiq.code-comfyui"
      echo "🧩 Instalando el panel Code ComfyUI en VS Code..."
      ;;
    *)
      echo "❌ Modo inválido: $mode"
      echo "   Usa 'comfyui_local_extension_install' o '... panel'."
      return 1
      ;;
  esac

  if "$code_cmd" --install-extension "$extension_id"; then
    echo "✅ Extensión instalada: $extension_id"
    echo "ℹ️  Asegúrate de iniciar ComfyUI con: comfyui_local_run --background"
    echo "ℹ️  URL esperada: http://127.0.0.1:$(_comfyui_local_port)"
    echo "ℹ️  Recarga la ventana de VS Code si la extensión no aparece."
  else
    echo "❌ No se pudo instalar $extension_id con $code_cmd."
    echo "   Alternativa: abre Ctrl+Shift+X y busca CodeComfy."
    return 1
  fi
}
