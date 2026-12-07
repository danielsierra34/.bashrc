# 700-comfyui-local

Scripts para ejecutar ComfyUI localmente en WSL. Este módulo es independiente de
`226-comfyui-mcp`, que configura Comfy Cloud como un MCP remoto.

## Comandos

```bash
comfyui_local_check
comfyui_local_install
comfyui_local_install --with-extension
comfyui_local_modelos
comfyui_local_pull
comfyui_local_pull wan21
comfyui_local_run --background
comfyui_local_open
comfyui_local_extension_install
```

La instalación usa `~/ComfyUI` por defecto. Se puede cambiar con:

```bash
export COMFYUI_LOCAL_ROOT="$HOME/ComfyUI"
export COMFYUI_LOCAL_PORT=8188
```

El descargador usa la CLI de Hugging Face para checkpoints individuales de SDXL,
SDXL Turbo y Stable Diffusion 1.5. FLUX.1-schnell se muestra en el catálogo, pero
requiere varios componentes; se recomienda instalarlo con ComfyUI Manager.

## Video con Wan 2.1

Ejecuta `comfyui_local_pull wan21` o elige la opción 5 del menú.
El comando descarga unos 10 GB de Hugging Face y coloca los archivos en
`models/diffusion_models/`, `models/text_encoders/` y `models/vae/`. Son los
archivos que requiere el flujo de texto a video Wan 2.1 1.3B.

Si interrumpes una descarga, ejecuta el mismo comando para reanudarla.
El comando omite los archivos que ya están en su destino.

## Integración con VS Code

`comfyui_local_extension_install` instala **CodeComfy**
(`mcp-tool-shop.codecomfy-vscode`), que envía prompts al API local de ComfyUI
y guarda las salidas en el workspace. Requiere ComfyUI en
`http://127.0.0.1:8188`.

Si solo quieres abrir el canvas de ComfyUI dentro de VS Code:

```bash
comfyui_local_extension_install panel
```

Esta variante instala **Code ComfyUI** (`piiq.code-comfyui`).

Si quieres instalar ComfyUI y la extensión de VS Code en un solo paso:

```bash
comfyui_local_install --with-extension
```

La instalación normal no intenta tocar VS Code; la opción permite mantener ambos
usos separados cuando solo necesitas el servidor local.

## Flujo recomendado

```bash
source ~/bashrc/aliases
comfyui_local_install
comfyui_local_check
comfyui_local_modelos
comfyui_local_pull
comfyui_local_run --background
comfyui_local_open
```

El lanzador usa el entorno de PyTorch de ComfyUI para detectar CUDA, ROCm o
Intel XPU. Si ninguna de estas opciones est? disponible, agrega `--cpu` tanto
en primer como en segundo plano. La generaci?n por CPU puede tardar m?s.
