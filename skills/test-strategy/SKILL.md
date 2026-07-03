---
name: test-strategy
description: >
  Define a estratégia de testes para um projeto, incluindo priorização, cobertura e plano de
  execução. Use esta skill para: "criar estratégia de teste", "plano de testes", "test plan",
  "priorizar testes", "o que testar primeiro", "cobertura de testes", "quais testes criar",
  "test matrix", "risk-based testing". Também aciona para: "como organizar os testes",
  "quantos testes criar", "quais cenários cobrir", "smoke vs regression". Consulte a referência
  test-pyramid.md para fundamentação teórica.
---

# Skill: Test Strategy

Define a estratégia de testes ideal para um projeto com base na sua análise.
Usa: output do `repo-analyzer` para basear as decisões.

---

## Referência

- `<SKILL_DIR>/references/strategy-framework.md` — Framework de decisão para estratégia

---

## Fluxo

### 1. Analisar contexto

Com base na análise do repo-analyzer, avalie:
- **Tamanho**: Monolito vs microsserviços? Quantos endpoints? Quantas páginas?
- **Criticidade**: Tem transações financeiras? Dados sensíveis? Compliance?
- **Maturidade**: Já tem testes? Cobertura atual? CI/CD?
- **Time**: QA dedicado ou devs fazem tudo?

### 2. Definir camadas de teste

```
                    ┌──────────┐
                    │   E2E    │  Poucos (5-15 fluxos críticos)
                   ┌┴──────────┴┐
                   │  API Tests  │  Médio (cobertura de contratos)
                  ┌┴────────────┴┐
                  │  Integration  │  Dentro do repo do sistema
                 ┌┴──────────────┴┐
                 │   Unit Tests    │  Dentro do repo do sistema
                 └────────────────┘
```

**Este repositório (automation-tests-agent) cobre:** API Tests + E2E
**Repo do sistema cobre:** Unit + Integration

### 3. Priorizar por risco

| Risco | Exemplo | Prioridade |
|-------|---------|-----------|
| **Financeiro** | Pagamento, cobrança, refund | 🔴 Crítico |
| **Segurança** | Auth, permissões, dados pessoais | 🔴 Crítico |
| **Core business** | CRUD principal, fluxo primário | 🟡 Alto |
| **Usabilidade** | Navegação, formulários, feedback | 🟡 Alto |
| **Funcional** | Filtros, busca, paginação | 🟢 Médio |
| **Edge case** | Limites, concorrência, timeout | 🔵 Baixo |

### 4. Definir suites

```
Smoke (5-10 testes, < 2 min)
  → Roda em cada deploy
  → Valida que o sistema está no ar e funcional
  → Login + 1 CRUD + 1 fluxo crítico

Regression (50-100 testes, < 15 min)
  → Roda em cada PR / release candidate
  → Cobre todos os endpoints e fluxos principais
  → Inclui validações, erros, auth

Full (100+ testes, < 30 min)
  → Roda diariamente ou por demanda
  → Inclui edge cases, performance, multi-browser
```

### 5. Gerar plano de testes

Output para o usuário:
```
📋 Plano de Testes — [nome do projeto]

🔴 Smoke Suite (deploy):
  - POST /auth/login (happy + error)
  - GET /[entidade principal] (list)
  - POST /[entidade principal] (create)
  - E2E: Login → Criar → Verificar

🟡 Regression Suite (PR):
  - Auth: login, register, refresh, logout, RBAC
  - [Módulo 1]: CRUD completo + validações
  - [Módulo 2]: CRUD completo + validações
  - E2E: Login, CRUD via UI, navegação

🟢 Full Suite (diário):
  - Tudo do regression +
  - Edge cases (limites, concorrência)
  - Error states (API offline, timeout)
  - Multi-browser (chromium, firefox)
  - Responsividade (mobile viewport)

📊 Estimativa:
  - API specs: ~X arquivos, ~Y testes
  - E2E specs: ~X arquivos, ~Y testes
  - Tempo estimado: smoke Xmin, regression Xmin, full Xmin
```
