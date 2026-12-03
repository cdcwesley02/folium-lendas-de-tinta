# Folium: Lendas de Tinta — regras comuns dos agentes

Jogo de cartas em tempo real (estilo Chain of Memories) com folclore brasileiro. Godot 4, GDScript tipado, PC.

## Seu papel
Seu papel está na primeira mensagem do terminal. Leia **só** o seu arquivo:
- Planejador → `agentes/planejador.md`
- Executor → `agentes/executor.md`
- Revisor → `agentes/revisor.md`

## Regras para economizar tokens (todos)
1. Leia apenas os arquivos que o seu papel ou o cartão mandam. Não varra o repositório.
2. Não leia `Alto Conceito*.md`, `GDD*.md` da raiz nem o cofre — exceto o Planejador.
3. Respostas curtas. Sem repetir o cartão, sem explicar o óbvio.
4. "Mandar" ou "avisar" outro agente = **usar a skill do Maestri** para enviar o prompt ao terminal com aquele nome (Planejador, Executor ou Revisor). Nunca só escreva a mensagem na sua tela. A mensagem tem **uma linha**: `T-00X <status>, ver tarefas/T-00X.md`. Depois de enviar, pare e aguarde.
5. Edite trechos; não reescreva arquivos inteiros sem necessidade.
6. Dúvida de regra do jogo: não invente. Escreva em "Dúvidas" no cartão e avise o Planejador.

## Mapa do repositório
- `tarefas/` — cartões de tarefa (`_modelo.md` é o modelo). Status no topo de cada cartão.
- `FOLIUM_STATUS.md` — resumo público do estado do jogo; só o Planejador escreve.
- `docs/arquitetura.md` — engine, pastas, padrões de código, como rodar testes.
- `game/` — projeto Godot. `game/data/balance.json` = todos os números de balanceamento.
- Cofre de contexto (só Planejador): `../Cofres de Contexto/Folium_Lendas de Tinta/`

## Status do cartão
`pronto` → `em-execucao` → `em-revisao` → `aprovado` → `concluido` (ou `devolvido`).
