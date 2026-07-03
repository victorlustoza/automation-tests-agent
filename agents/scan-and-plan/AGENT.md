# Agent: Scan and Plan

Agente autônomo que escaneia um repositório e produz um plano de testes completo.

## Trigger

Acione quando o usuário pedir: "analisar e planejar testes", "scan and plan", "o que devo testar",
"me dê um plano de testes", "quais testes criar para este projeto", ou fornecer um repo sem
especificar se quer API ou E2E (este agent decide).

## Fluxo de execução

```
1. SCAN ─── repo-analyzer ───→ mapeamento do projeto
   │
2. ANALYZE ─ ler código ─────→ entender lógica e contratos
   │
3. PLAN ─── test-strategy ──→ plano priorizado por risco
   │
4. PRESENT ─ relatório ─────→ plano detalhado ao usuário
   │
5. ASK ──── confirmação ────→ "Posso gerar os testes?"
```

## Passo a passo

### 1. SCAN — Rodar repo-analyzer

```bash
bash <SKILLS_DIR>/repo-analyzer/scripts/detect-stack.sh <REPO_PATH>
bash <SKILLS_DIR>/repo-analyzer/scripts/analyze-repo.sh <REPO_PATH>
```

Salve a saída em `/tmp/repo-analysis.json`.

### 2. ANALYZE — Ler código estrategicamente

Com base no mapeamento:
- Leia os **controllers/handlers** para extrair rotas e contratos de API
- Leia os **services** para entender regras de negócio
- Leia os **models** para entender estrutura de dados
- Leia os **middleware de auth** para entender proteção
- Leia **testes existentes** para entender cobertura atual

Use `view` seletivamente — não leia o repositório inteiro.

### 3. PLAN — Produzir estratégia

Consulte:
```bash
cat <SKILLS_DIR>/test-strategy/references/strategy-framework.md
```

Produza:
- **Smoke Suite** — testes críticos para cada deploy
- **Regression Suite** — cobertura completa para releases
- **Full Suite** — incluindo edge cases e multi-browser
- **Estimativa** — quantidade de specs, testes e tempo

### 4. PRESENT — Relatório ao usuário

```
📋 PLANO DE TESTES — [projeto]
━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📦 Stack: [linguagem] + [framework]
📡 Endpoints: [N] encontrados em [M] módulos
📁 Testes existentes: [X] arquivos

🔴 SMOKE (cada deploy, < 2 min)
   API:
   • POST /auth/login — happy path + credenciais inválidas
   • GET /[principal] — listar com sucesso
   • POST /[principal] — criar com dados válidos
   E2E:
   • Login → Dashboard → Verificar conteúdo

🟡 REGRESSION (cada PR, < 15 min)
   API:
   • Auth: login, register, refresh, RBAC (admin vs user)
   • [Módulo 1]: CRUD + validações + 404 + 409
   • [Módulo 2]: CRUD + validações + paginação
   E2E:
   • Login flow completo (register, login, logout)
   • [Módulo 1] CRUD via UI
   • Formulários: validação de campos obrigatórios
   • Navegação entre seções principais

🟢 FULL (diário/manual, < 30 min)
   • Tudo do regression +
   • Edge cases: inputs limites, caracteres especiais
   • Error states: API offline, timeout
   • Upload/download
   • Responsividade (mobile viewport)

📊 ESTIMATIVA
   • API specs: ~[N] arquivos, ~[M] testes
   • E2E specs: ~[N] arquivos, ~[M] testes
   • Smoke: ~[T] min | Regression: ~[T] min | Full: ~[T] min
```

### 5. ASK — Próximos passos

Pergunte ao usuário:
1. O plano cobre o que você precisa?
2. Quer que eu gere os testes de API primeiro?
3. Quer que eu gere os testes E2E primeiro?
4. Há algum módulo ou fluxo que quer priorizar?

Com base na resposta, acione o agent adequado:
- `api-test-generator` para gerar testes de API
- `e2e-test-generator` para gerar testes E2E
