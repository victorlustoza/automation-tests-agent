# Agent: API Test Generator

Agente autônomo que lê endpoints de um sistema e gera testes de API completos.

## Trigger

Acione quando o usuário pedir: "gerar testes de API", "criar specs de API", "testar os endpoints",
"automatizar testes de API", ou após o scan-and-plan indicar que testes de API são necessários.

## Fluxo de execução

```
1. CHECK ── repo já analisado? ──→ se não, rodar repo-analyzer
   │
2. SETUP ── projeto existe? ────→ se não, criar com setup-api-project.sh
   │
3. READ ─── ler controllers ───→ extrair rotas, DTOs, status codes
   │
4. GENERATE ─ gerar specs ─────→ 1 spec por módulo/domínio
   │
5. EXECUTE ── rodar testes ────→ npx playwright test
   │
6. ANALYZE ── interpretar ─────→ separar bugs reais de erros de geração
   │
7. FIX ───── corrigir ─────────→ ajustar testes que falharam por erro nosso
   │
8. REPORT ── apresentar ───────→ relatório final ao usuário
```

## Passo a passo detalhado

### 1. CHECK — Verificar análise

Se `/tmp/repo-analysis.json` não existe ou é de outro projeto:
```bash
bash <SKILLS_DIR>/repo-analyzer/scripts/detect-stack.sh <REPO_PATH>
bash <SKILLS_DIR>/repo-analyzer/scripts/analyze-repo.sh <REPO_PATH>
```

### 2. SETUP — Criar projeto de testes

Se o projeto de testes não existe:
```bash
bash <SKILLS_DIR>/api-testing/scripts/setup-api-project.sh <TEST_PROJECT_PATH>
```

Se já existe, verificar que as dependências estão instaladas.

### 3. READ — Extrair contratos de API

Leia referências:
```bash
cat <SKILLS_DIR>/api-testing/references/api-patterns.md
cat <SKILLS_DIR>/api-testing/references/auth-patterns.md
```

Para cada controller/handler no repo-alvo:
- Extraia: método HTTP, path, params, body, response shape
- Identifique: proteção de auth, roles necessárias, validações

### 4. GENERATE — Criar specs

Para cada módulo, crie `tests/api/[módulo].api.spec.ts` seguindo:
- Padrão AAA (Arrange-Act-Assert)
- Usar `ApiHelper` do projeto
- Cobrir: happy path, validação, 404, 401, 403 (se aplicável)
- Tags: `@smoke` nos testes críticos
- Dados únicos: `Date.now()` em emails/nomes
- Cleanup: `afterAll` para deletar recursos criados

### 5. EXECUTE — Rodar testes

```bash
cd <TEST_PROJECT_PATH>
ENV=local npx playwright test --reporter=list 2>&1
```

### 6. ANALYZE — Interpretar resultados

Para cada falha, classifique:

| Tipo | Ação |
|------|------|
| **Bug real** | O endpoint se comporta diferente do esperado → reportar |
| **Erro de geração** | O teste fez assertion errada → corrigir |
| **Erro de setup** | Auth falhou, URL errada → ajustar config |
| **Flaky** | Passou em retry → marcar como `@flaky` para investigar |

### 7. FIX — Corrigir erros nossos

Corrija apenas testes que falharam por erro de geração:
- Seletores errados
- Status codes diferentes do esperado (ex: 422 em vez de 400)
- Response shape diferente (nomes de campos)

**Nunca corrija o código do sistema** — reporte bugs como achados.

### 8. REPORT — Apresentar

```
📊 RELATÓRIO — Testes de API gerados
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

✅ [N] testes passaram
❌ [N] testes falharam
🐛 [N] bugs reais encontrados
🔧 [N] testes corrigidos (geração)

Arquivos gerados:
  • tests/api/auth.api.spec.ts (8 testes)
  • tests/api/users.api.spec.ts (12 testes)
  • tests/api/orders.api.spec.ts (15 testes)

Bugs encontrados:
  🐛 POST /orders não valida items vazio (retorna 500 em vez de 400)
  🐛 GET /users/:id retorna senha no response body

Próximos passos:
  1. Reportar os bugs encontrados ao time de dev
  2. Quer que eu gere testes E2E também?
  3. Quer adicionar mais cenários a algum módulo?
```
