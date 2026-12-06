# llama-manager

Gerenciador local de modelos GGUF executados exclusivamente com **llama.cpp**.
Os modelos são identificados por repositórios do **Hugging Face** e carregados
pelo mecanismo nativo `-hf` do llama.cpp.

## Estrutura

```text
llama-manager/
├── llama-manager.sh    # Única interface de gerenciamento
├── lib/                # Implementação dos comandos e funções compartilhadas
├── presets/            # Configuração individual de cada modelo
├── templates/          # Templates de chat específicos dos modelos
└── install-service.sh  # Instalação do serviço systemd do usuário
```

O código-fonte do llama.cpp, a toolchain CUDA e ferramentas auxiliares são
mantidos em diretórios locais ignorados pelo Git.

## Manager

O ponto de entrada oficial é `llama-manager.sh`:

| Comando | Ação |
|---|---|
| `install` | Clona o llama.cpp oficial e realiza a primeira compilação CUDA. |
| `update` | Atualiza o checkout pelo Git (fast-forward) e recompila. |
| `build` | Recompila o código-fonte local sem buscar atualizações. |
| `status` | Mostra estado do repositório, build e serviço. |
| `stop` | Para o serviço systemd do router, se estiver ativo. |
| `serve` | Inicia o router ou um servidor individual. |
| `cli` | Executa o llama-cli com o preset selecionado. |
| `test` | Executa um teste rápido do modelo. |
| `download` | Baixa o modelo do Hugging Face usando o llama.cpp. |
| `list` | Lista os presets disponíveis. |
| `help` | Mostra a ajuda. |

Exemplos:

```bash
./llama-manager.sh install
./llama-manager.sh update
./llama-manager.sh build
./llama-manager.sh status
./llama-manager.sh list

PRESET=qwen3.8 ./llama-manager.sh router-config
PRESET=qwen3.8 ./llama-manager.sh download
PRESET=inkling2mini ./llama-manager.sh test
REASONING_EFFORT=medium ./llama-manager.sh serve
```

## Presets

Cada arquivo `presets/<id>.sh` declara a configuração de um modelo. Deve conter
um cabeçalho `# Description: ...` e um `HF_REPO="publicador/repositorio:quant"`.
Os demais valores sobrescrevem os padrões do runtime ou podem ser ajustados
por variáveis de ambiente.

Para adicionar um modelo, crie um arquivo em `presets/`. A listagem e a
configuração do router descobrem os arquivos automaticamente.

## Templates de chat

Templates customizados ficam em `templates/`, com nomes derivados do modelo
que os utiliza:

- `templates/gemma4.jinja`: template próprio do Gemma 4.
- `templates/qwen3.8.jinja`, `templates/qwen3.5.jinja`, `templates/qwen4.jinja` e `templates/omnicoder.jinja`: nomes por modelo que apontam para o template Qwen/OpenAI compartilhado em `templates/qwen-openai.jinja`.

Os aliases evitam duplicar o mesmo conteúdo e deixam explícito quais modelos dependem desse template compartilhado.

Um preset que necessite de template próprio deve apontar para o arquivo nessa
pasta por meio de `--chat-template-file "$SCRIPT_DIR/templates/<modelo>.jinja"`.
Modelos que usam o template nativo do llama.cpp não precisam adicionar arquivo.

## Biblioteca

- `lib/repository.sh`: clone e atualização do repositório oficial.
- `lib/build.sh`: toolchain CUDA e compilação.
- `lib/manager.sh`: comandos administrativos do manager.
- `lib/presets.sh`: descoberta, listagem e carregamento dos presets.
- `lib/model_args.sh`: resolução da origem Hugging Face.
- `lib/llama_args.sh`: montagem dos argumentos comuns do llama.cpp.
- `lib/router_config.sh`: serialização dos presets para o router.
- `lib/display.sh`: exibição da configuração resolvida.

## Serviço systemd

Para instalar o router como serviço do usuário:

```bash
./install-service.sh
```

O serviço executa `llama-manager.sh serve`. O manager não inicia o serviço
automaticamente durante instalação ou atualização.

## Regras do projeto

- Runtime de inferência: llama.cpp.
- Repositório de código: llama.cpp oficial em `ggml-org/llama.cpp`.
- Origem dos modelos: Hugging Face, sem dependência ou integração com Ollama.
- O cache local é armazenamento; não é uma origem alternativa de modelos.
- Presets e templates pertencem a este projeto; o checkout do llama.cpp é
  separado e não deve misturar alterações deste gerenciador.
