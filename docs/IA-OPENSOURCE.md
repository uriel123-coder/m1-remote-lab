# IA open source en el lab (M1 8 GB)

## Motor recomendado: **Ollama**

Fácil, mantenido, API local en `127.0.0.1:11434`, sirve para CLI y para enganchar agentes.

```bash
m1lab install ollama
# o:
sudo ./install.sh --step ollama

ollama list
ollama run llama3.2:1b
```

En Asahi suele ir **CPU** (a veces Vulkan/GPU según drivers). Con 8 GB hay que elegir modelos **chicos**.

---

## Modelos que sí caben bien (recomendados)

| Modelo (Ollama) | Tamaño aprox. | Uso |
|-----------------|---------------|-----|
| **`llama3.2:1b`** | ~1 GB | Chat rápido, default del repo |
| **`qwen2.5:1.5b`** | ~1 GB | Código / razonar ligero |
| **`gemma2:2b`** | ~1.6 GB | Buen equilibrio |
| **`phi3:mini`** | ~2 GB | Capaz, más justo en 8 GB |
| **`deepseek-r1:1.5b`** | ~1 GB | “Thinking” liviano |

Instalar el pack recomendado:

```bash
m1lab install ollama-models
# o: ollama pull llama3.2:1b && ollama pull qwen2.5:1.5b
```

## Modelos a evitar en 8 GB (si también corres Cursor/Docker)

- 7B / 8B / 13B+ a full (se van a swap y todo se pone lento)
- Cualquier cosa > ~4 GB de pesos **mientras** tienes agente + browser + Docker

Si solo usas Ollama y cierras lo demás, un **3B–7B Q4** a veces aguanta; prueba con cuidado (`free -h`).

---

## Cómo usarlo “de la mejor manera”

```bash
# Chat
ollama run llama3.2:1b

# API (para scripts / otros tools)
curl http://127.0.0.1:11434/api/generate -d '{
  "model": "llama3.2:1b",
  "prompt": "Hola",
  "stream": false
}'
```

Desde tu otra Mac por Tailscale (si expones Ollama solo en mesh — avanzado):

```bash
# En el lab (opcional, solo Tailscale):
# Environment OLLAMA_HOST=0.0.0.0:11434  + firewall solo 100.x
```

Por defecto Ollama escucha en localhost: más seguro. Usa SSH tunnel:

```bash
# En tu Mac cliente:
ssh -L 11434:127.0.0.1:11434 m1-lab
# Luego apuntas clientes locales a localhost:11434
```

### Con agentes

- **Cursor / Claude / Codex** siguen siendo los mejores para *editar código* (cloud).
- **Ollama** en el lab = modelos **tuyos**, sin API key, para chat, RAG chico, scripts, pruebas offline.
- Puedes combinar: agente cloud escribe código; Ollama resume logs locales.

### Otras stacks open source (opcionales)

| Stack | Notas en 8 GB |
|-------|----------------|
| **llama.cpp** | Más control; más manual |
| **LM Studio** | Más GUI; mejor en macOS que en lab headless |
| **vLLM / text-gen-webui** | Pesados para 8 GB |
| **Open WebUI** + Ollama | Chat web bonito; suma RAM |

Default del repo = **Ollama + modelos 1B–2B**.
