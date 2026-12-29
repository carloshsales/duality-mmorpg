# AGENTS.md — Duality (pré-alpha)

Responda em pt-BR. Código em inglês. Documentação em pt-BR.

## Escopo

- O escopo está em `docs/pre-alpha.md`; as decisões, em `docs/decisoes.md`. Em conflito, vale `docs/pre-alpha.md`.
- Uma task por sessão, sempre em uma sessão nova. Só altere os arquivos permitidos pela task. Se a task pedir algo fora do escopo, pare e pergunte.
- Ao terminar, escreva o handoff e encerre; não comece outra task na mesma sessão.

## Quando perguntar

Pergunte antes de:

- mexer em escopo (o que entra, o que sai);
- decidir arquitetura (pastas, módulos, dependências, onde a lógica mora);
- criar ou mudar dados de jogo (nomes de atributos, skills, itens, raridades, números de balanceamento);
- editar `docs/`;
- tocar em arquivo fora dos permitidos pela task;
- seguir com uma task ambígua.

Não pergunte sobre nome de variável, estrutura interna já especificada, correção de erro de compilação, rodar o teste, formato de mensagem ou comentário.

Como perguntar: uma vez por decisão, em lote, com opções curtas. Subagente não pergunta direto ao dono: devolve a dúvida ao agente principal, que pergunta.

## Limites

- Git: `add`, `commit` e `push` na `main` são permitidos. Qualquer outro comando que mude o repositório (reset, checkout, stash, merge, rebase, tag, branch, rm, force push) continua proibido; peça ao dono.
- Nunca execute npm nem instalações.
- Nunca abra o jogo nem o editor. Só rode `bash tools/test.sh` e leia arquivos.
- Nunca instale addons. Nada além da Godot Engine.

## Pronto

- Depois de editar qualquer `.gd`, rode `bash tools/test.sh`. Só diga pronto com 0 falhas e cole o resumo no handoff.
- Ao terminar: `docs/handoff.md` com até 10 linhas, o resumo dos testes e a mensagem do commit feito.

## Agentes

- `revisor` (subagente, só leitura): use para revisar as mudanças de uma task antes do handoff.
