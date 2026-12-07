# 600-ollama

Flujo completo para instalar Ollama, descargar modelos recomendados y crear variantes personalizadas.

## Funciones destacadas
- ollama_install: instala zstd y ejecuta el script oficial de Ollama.
- continue_install: instala la extensión Continue en VS Code usando `code` o `code.exe`, para conectar VS Code con los modelos de Ollama.
- continue_configure_ollama: crea el manifiesto YAML con `model: AUTODETECT`; Continue consulta automáticamente los modelos instalados con Ollama.
- Si el `config.yaml` de Continue ya existe con `models: []`, `continue_configure_ollama` lo completa sin reemplazar el resto de la configuración.
- ollama_modelos: miniaplicación interactiva con un catálogo curado agrupado por tamaño/consumo aproximado; eliges el número y descarga el modelo con `ollama pull`.
- En macOS/Apple Silicon el catálogo incluye también `x/flux2-klein:4b`, `x/flux2-klein:9b` y `x/z-image-turbo` para generación de imágenes. En Debian/WSL se ocultan automáticamente porque requieren el runtime MLX; para Linux usa ComfyUI.
- En Debian/WSL, `ollama_modelos` muestra esas opciones como informativas, pero no las ofrece para descarga porque `ollama pull` devuelve el error de runtime MLX.
- ollama_pull: alias compatible para la misma miniaplicación.
- ollama_modelfile_generate: guía paso a paso para generar Modelfiles (rol, parámetros, contexto, etc.).
- ollama_model_generate: combina un modelo base local con un Modelfile existente y crea un modelo nuevo listo para ollama run.
- ollama_assistant: panel interactivo que expone/oculta el servicio Ollama, abre puertos en la LAN, muestra los modelos cargados y publica instrucciones HTTP para clientes externos.

El resto de funciones con prefijo _ son utilidades internas que soportan los menús, helpers de firewall (ufw) y plantillas HTTP. No necesitas invocarlas manualmente.
