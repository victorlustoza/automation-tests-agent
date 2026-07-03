# Framework de Estratégia de Testes

## Pirâmide de testes — distribuição ideal

```
           E2E (5-10%)
          /           \
       API Tests (20-30%)
      /                 \
   Integration (20-30%)
  /                     \
  Unit Tests (40-50%)
```

**Regra de ouro:** Se um cenário pode ser coberto por um teste de nível mais baixo, cubra lá.
Reserve API/E2E para o que SÓ pode ser testado nessa camada.

---

## Quando usar cada tipo

### Testes de API (este repo)
- Validar contratos HTTP (status codes, response shapes, headers)
- Testar regras de negócio que são expostas via endpoints
- Testar autenticação e autorização em nível de endpoint
- Testar integrações entre serviços (em microsserviços)
- Testar paginação, filtros e query params
- Testes de contrato (consumer-driven)

### Testes E2E (este repo)
- Fluxos críticos de ponta a ponta (login → ação → resultado)
- Fluxos que envolvem múltiplas páginas/steps
- Comportamentos que dependem de JavaScript no browser
- Verificação visual (layout, responsividade)
- Fluxos com upload, download, drag-and-drop
- Cenários que precisam de estado do browser (cookies, localStorage)

### Testes unitários (repo do sistema)
- Lógica de negócio pura (cálculos, validações, transformações)
- Funções utilitárias
- Modelos com métodos computados
- Guards, pipes, middleware (isolados)

### Testes de integração (repo do sistema)
- Repository + banco de dados
- Service + repository (sem mock)
- Controller + service (sem mock)
- Middleware chain completo

---

## Risk-Based Testing (RBT)

Priorize testes pelo cruzamento de **probabilidade de falha** × **impacto da falha**:

```
           Alto impacto │ Testar bastante     │ Testar MUITO
                        │ (API + E2E)         │ (API + E2E + smoke)
           ─────────────┼─────────────────────┼────────────────────
           Baixo impacto│ Testar pouco        │ Testar moderado
                        │ (API básico)        │ (API + edge cases)
                        │                     │
                        └─────────────────────┴────────────────────
                          Baixa probabilidade   Alta probabilidade
```

---

## Test Tags e execução por contexto

| Tag | Quando rodar | O que contém |
|-----|-------------|-------------|
| `@smoke` | Cada deploy, cada PR | Login + CRUD básico + health |
| `@regression` | Release candidate, nightly | Todos os fluxos principais |
| `@critical` | Cada deploy | Apenas fluxos com dinheiro/segurança |
| `@slow` | Apenas nightly/manual | Testes que levam >10s |
| `@flaky` | Excluso de CI, investigar | Testes instáveis para correção |

---

## Métricas de qualidade dos testes

| Métrica | Bom | Aceitável | Ruim |
|---------|-----|-----------|------|
| Smoke suite time | < 2 min | < 5 min | > 5 min |
| Regression time | < 15 min | < 30 min | > 30 min |
| Flaky rate | < 1% | < 5% | > 5% |
| False positive rate | 0% | < 2% | > 2% |
| Bug escape rate | < 5% | < 15% | > 15% |

---

## Checklist de cobertura mínima

### API
- [ ] Todos os endpoints documentados têm pelo menos 1 teste
- [ ] Todos os endpoints POST/PUT têm teste de validação (400)
- [ ] Todos os endpoints protegidos têm teste de auth (401)
- [ ] Endpoints com roles têm teste de authorization (403)
- [ ] GET por ID tem teste de not found (404)
- [ ] Endpoints com uniqueness têm teste de conflict (409)
- [ ] Happy path de cada endpoint tem tag @smoke

### E2E
- [ ] Login/logout funciona
- [ ] CRUD principal funciona via UI
- [ ] Formulários validam campos obrigatórios
- [ ] Navegação entre páginas principais funciona
- [ ] Mensagens de erro são exibidas para o usuário
- [ ] Fluxo crítico do negócio funciona ponta-a-ponta
