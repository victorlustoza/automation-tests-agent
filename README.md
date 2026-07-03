# automation-tests-agent

Repositório portátil de **skills** e **agents** para automação de testes com IA.  
Clone, aponte para qualquer projeto e gere testes de API e E2E com as melhores práticas do mercado.

---

## Quick start

```bash
# 1. Clone
git clone https://github.com/seu-usuario/automation-tests-agent.git

# 2. Instale as skills no Claude Code / Claude Desktop
bash automation-tests-agent/scripts/install-skills.sh

# 3. No Claude, aponte para qualquer projeto
#    "Analise o repositório em /meu/projeto e gere testes de API"
```

---

## O que contém

### Skills (conhecimento + scripts reutilizáveis)

| Skill | O que faz |
|-------|-----------|
| `repo-analyzer` | Lê qualquer repositório, detecta stack, mapeia módulos/rotas/models |
| `api-testing` | Gera testes de API (Playwright APIRequestContext como padrão) |
| `e2e-testing` | Gera testes E2E de UI com Playwright |
| `test-strategy` | Define estratégia de teste, priorização e cobertura |

### Agents (fluxos autônomos orquestrados)

| Agent | O que faz |
|-------|-----------|
| `scan-and-plan` | Escaneia o repo → produz plano de testes completo |
| `api-test-generator` | Lê endpoints → gera specs de API → executa → refina |
| `e2e-test-generator` | Mapeia UI → gera specs E2E → executa → refina |
| `test-reviewer` | Audita testes existentes → sugere melhorias |

### Templates (projetos prontos para copiar)

| Template | Stack |
|----------|-------|
| `playwright-api` | Playwright APIRequestContext + TypeScript |
| `supertest` | Supertest + Jest + TypeScript |
| `playwright-e2e` | Playwright E2E + TypeScript |

### Docs (referências de boas práticas)

| Doc | Conteúdo |
|-----|----------|
| `best-practices.md` | Princípios de QA e dev para testes de qualidade |
| `test-pyramid.md` | Pirâmide de testes e onde cada tipo se encaixa |
| `ci-cd-integration.md` | Integração com CI/CD (GitHub Actions, GitLab CI, etc.) |

---

## Arquitetura: Skill vs Agent

```
┌─────────────────────────────────────────────────────────┐
│  AGENT = orquestrador (usa skills em sequência)          │
│                                                          │
│  scan-and-plan                                           │
│    ├── usa: repo-analyzer (skill)                        │
│    ├── usa: test-strategy (skill)                        │
│    └── output: plano de testes priorizado                │
│                                                          │
│  api-test-generator                                      │
│    ├── usa: repo-analyzer (skill)                        │
│    ├── usa: api-testing (skill)                          │
│    └── output: specs de teste executáveis                │
│                                                          │
│  e2e-test-generator                                      │
│    ├── usa: repo-analyzer (skill)                        │
│    ├── usa: e2e-testing (skill)                          │
│    └── output: specs E2E executáveis                     │
│                                                          │
│  test-reviewer                                           │
│    ├── usa: repo-analyzer (skill)                        │
│    ├── usa: test-strategy (skill)                        │
│    └── output: relatório de qualidade dos testes         │
│                                                          │
│  SKILL = conhecimento + ferramentas (usada por agents)   │
│    repo-analyzer, api-testing, e2e-testing, test-strategy│
└─────────────────────────────────────────────────────────┘
```

---

## Filosofia

1. **Testes unitários e de integração** → dentro do repositório do sistema (responsabilidade do dev)
2. **Testes de API e E2E** → neste repositório separado (responsabilidade do QA / automação)
3. **Caixa preta** → este repo trata o sistema como externo, testando contratos e fluxos
4. **Multi-ambiente** → mesmos testes rodam contra dev, staging e produção
5. **CI/CD-ready** → templates já incluem configs para pipelines

---

## Requisitos

- Node.js 18+
- Claude Code ou Claude Desktop com skills habilitadas
- Playwright (instalado via templates)

---

## Licença

MIT
