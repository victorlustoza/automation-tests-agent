# Agent: E2E Test Generator

Agente autônomo que mapeia a UI de um sistema e gera testes E2E com Playwright.

## Trigger

Acione quando o usuário pedir: "gerar testes E2E", "testar a interface", "criar specs E2E",
"automatizar testes de UI", "testar fluxos do usuário", ou após o scan-and-plan indicar E2E.

## Fluxo de execução

```
1. CHECK ── repo analisado? ───→ se não, rodar repo-analyzer
   │
2. SETUP ── projeto existe? ───→ se não, criar com setup-e2e-project.sh
   │
3. MAP ──── app rodando? ──────→ mapear UI (páginas, forms, ações)
   │
4. PAGES ── criar Page Objects ─→ 1 PO por página/módulo
   │
5. GENERATE ─ gerar specs ─────→ 1 spec por fluxo E2E
   │
6. EXECUTE ── rodar testes ────→ npx playwright test
   │
7. DEBUG ─── screenshots ──────→ analisar falhas visualmente
   │
8. FIX ───── corrigir ─────────→ ajustar seletores e waits
   │
9. REPORT ── apresentar ───────→ relatório final
```

## Passo a passo detalhado

### 1. CHECK — Verificar análise

Se o repo não foi analisado, rode repo-analyzer primeiro.

### 2. SETUP — Criar projeto

```bash
bash <SKILLS_DIR>/e2e-testing/scripts/setup-e2e-project.sh <TEST_PROJECT_PATH>
```

### 3. MAP — Mapear a aplicação

Pergunte ao usuário:
- URL do app (ex: `http://localhost:3000`)
- Credenciais de teste
- Fluxo prioritário

Se o app está acessível, navegue e identifique:
- Páginas principais e suas URLs
- Formulários e seus campos
- Botões de ação
- Menus de navegação
- Modais e confirmações

### 4. PAGES — Criar Page Objects

Leia referência:
```bash
cat <SKILLS_DIR>/e2e-testing/references/page-objects.md
```

Para cada página, crie `pages/[nome].page.ts`:
- Extender `BasePage`
- Seletores privados (getByRole, getByLabel, getByTestId)
- Ações públicas (login, fillForm, submit, clickItem)
- Estado para assertions (get errors, get items)

### 5. GENERATE — Criar specs

Leia referência:
```bash
cat <SKILLS_DIR>/e2e-testing/references/e2e-patterns.md
```

Prioridade de geração:
1. `auth.e2e.spec.ts` — Login, register, logout
2. `[principal].e2e.spec.ts` — CRUD do módulo principal
3. `navigation.e2e.spec.ts` — Navegação entre seções
4. `forms.e2e.spec.ts` — Validações de formulário

### 6. EXECUTE — Rodar testes

```bash
cd <TEST_PROJECT_PATH>
npx playwright test --reporter=list 2>&1
```

### 7. DEBUG — Analisar falhas

Para cada falha:
1. Verifique o erro no output
2. Se timeout: o seletor pode estar errado → tire screenshot para verificar
3. Se navigation failed: URL pode estar errada
4. Se strict mode: múltiplos elementos encontrados → refinar seletor

```typescript
// Adicionar screenshot debug temporário
await page.screenshot({ path: '/tmp/debug-[nome].png', fullPage: true });
```

Use `view` no screenshot para analisar visualmente o estado da página.

### 8. FIX — Corrigir

- Ajustar seletores (CSS classes mudam, roles são estáveis)
- Adicionar waits (`waitForLoadState`, `waitForURL`)
- Ajustar timeouts para endpoints lentos
- Refinar Page Objects com seletores mais específicos

### 9. REPORT — Apresentar

```
📊 RELATÓRIO — Testes E2E gerados
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

✅ [N] testes passaram
❌ [N] testes falharam (após fix)
🐛 [N] bugs de UI encontrados

Page Objects:
  • pages/login.page.ts
  • pages/dashboard.page.ts
  • pages/products.page.ts

Specs:
  • tests/e2e/auth.e2e.spec.ts (5 testes)
  • tests/e2e/products.e2e.spec.ts (8 testes)
  • tests/e2e/navigation.e2e.spec.ts (4 testes)

Bugs de UI:
  🐛 Botão "Salvar" fica desabilitado após erro de validação (não volta ao normal)
  🐛 Toast de sucesso não aparece após deletar item

Screenshots de referência salvos em: reports/screenshots/
```
