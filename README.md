# llama-models

Gerenciador local de modelos GGUF executados exclusivamente com **llama.cpp**.
Os modelos são identificados por repositórios do **Hugging Face** e carregados
pelo mecanismo nativo `-hf` do llama.cpp.

## Estrutura

```text
llama-models/
├── run-llama.sh       # Entrada e despacho dos comandos
├── presets/           # Um arquivo por modelo
├── lib/               # Funções compartilhadas do runtime
├── *.jinja            # Templates de chat usados por presets
└── install-service.sh # Instalação do serviço do usuário
```

### Presets

Cada arquivo `presets/<id>.sh` declara a configuração de um modelo. Deve conter
um cabeçalho `# Description: ...` e um `HF_REPO="publicador/repositorio:quant"`.
Os demais valores sobrescrevem os padrões do runtime ou podem ser ajustados
por variáveis de ambiente.

Para adicionar um modelo, crie apenas um novo arquivo em `presets/`. A listagem
e a configuração do router descobrem os arquivos automaticamente.

### Biblioteca

- `lib/presets.sh`: descoberta, listagem e carregamento dos presets.
- `lib/model_args.sh`: resolução da origem Hugging Face.
- `lib/llama_args.sh`: montagem dos argumentos comuns do llama.cpp.
- `lib/router_config.sh`: serialização dos presets para o router.
- `lib/display.sh`: exibição da configuração resolvida.

## Regras do projeto

- Runtime de inferência: llama.cpp.
- Origem dos modelos: Hugging Face, sem dependência ou integração com Ollama.
- O cache local é armazenamento; não é uma origem alternativa de modelos.
- O router continua usando a configuração de presets gerada pelo launcher.

## Comandos

```bash
./run-llama.sh list
PRESET=qwen3.8 ./run-llama.sh router-config
PRESET=qwen3.8 ./run-llama.sh download
./run-llama.sh serve
```
