# Ollama

<!--description-start-->
Local LLM inference server using [Ollama](https://ollama.ai/).
<!--description-end-->

<!--header-start-->
**Namespace:** `ollama`  
**Deployment:** Helm, [otwld/ollama](https://github.com/otwld/ollama-helm)  
**Web:** [ollama.com](https://ollama.com/)  
<!--header-end-->

## Configuration

- Pre-pulls the `llama3.2` model on startup
- Persistent storage (50Gi) for downloaded models
- No GPU acceleration configured by default

## Access

```bash
kubectl port-forward svc/ollama 11434:11434 -n ollama
```

API available at `http://localhost:11434`.
