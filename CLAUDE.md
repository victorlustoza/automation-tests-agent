# CLAUDE.md — Instruções para Claude Code

Este é o repositório `automation-tests-agent`, um toolkit de automação de testes com IA.

## Contexto

Este repositório contém skills e agents para gerar testes de API e E2E para qualquer projeto.
Os testes gerados aqui tratam o sistema-alvo como **caixa preta** (não acessam código interno).

## Estrutura

- `skills/` — Conhecimento e scripts reutilizáveis (SKILL.md + scripts/ + references/)
- `agents/` — Fluxos autônomos que orquestram skills (AGENT.md)
- `templates/` — Projetos de teste prontos para copiar e customizar
- `docs/` — Referências de boas práticas
- `scripts/` — Scripts de setup e instalação

## Fluxo padrão

1. **Receber o path ou URL do sistema-alvo** do usuário
2. **Executar `repo-analyzer`** para mapear o sistema
3. **Executar o agent adequado** (api-test-generator, e2e-test-generator, scan-and-plan)
4. **Gerar testes** usando templates e padrões das references
5. **Executar e refinar** até os testes passarem

## Convenções

- Linguagem dos testes: **TypeScript** (padrão), adaptável se o usuário pedir
- Framework de API: **Playwright APIRequestContext** (padrão)
- Framework E2E: **Playwright** (padrão)
- Padrão de teste: **AAA (Arrange-Act-Assert)**
- Nomenclatura: `[módulo].api.spec.ts` para API, `[módulo].e2e.spec.ts` para E2E
- Configs multi-ambiente em `config/environments.ts`

## Regras

- Nunca hardcode credenciais — use variáveis de ambiente
- Testes devem ser independentes (não depender de ordem)
- Cada spec testa um módulo/fluxo
- Limpar dados de teste após cada suite (afterAll)
- Screenshots só on-failure para E2E
- Sempre validar status code + body shape + headers relevantes em API
