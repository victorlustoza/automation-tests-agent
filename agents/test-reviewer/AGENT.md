# Agent: Test Reviewer

Agente autônomo que audita testes existentes e sugere melhorias de qualidade.

## Trigger

Acione quando o usuário pedir: "revisar meus testes", "auditar testes", "melhorar testes",
"test review", "qualidade dos testes", "meus testes estão bons?", "o que falta nos testes".

## Fluxo de execução

```
1. SCAN ──── repo-analyzer ──→ mapear estrutura e testes existentes
   │
2. READ ──── ler specs ──────→ analisar cada arquivo de teste
   │
3. ASSESS ── avaliar ────────→ pontuar qualidade por critérios
   │
4. GAPS ──── identificar ───→ o que falta cobrir
   │
5. REPORT ── relatório ─────→ achados + recomendações priorizadas
```

## Critérios de avaliação

### Por arquivo de teste

| Critério | Bom ✅ | Ruim ❌ |
|----------|--------|--------|
| **Nomes** | Descritivos (`should return 404 when not found`) | Genéricos (`test1`, `test api`) |
| **Padrão AAA** | Arrange-Act-Assert claro | Tudo misturado |
| **Isolamento** | Cada teste independente | Dependem de ordem |
| **Cleanup** | afterAll limpa dados | Lixo no banco |
| **Assertions** | Específicas (status + body shape) | `toBeTruthy()` genérico |
| **Dados** | Únicos (timestamp/UUID) | Hardcoded fixos |
| **Auth** | Centralizada (helper/setup) | Login repetido em cada teste |
| **Mocks** | Serviços externos mockados | Bate em API real de terceiros |
| **Edge cases** | Testa limites, null, vazio | Só happy path |
| **Error handling** | Testa 400, 401, 404, 500 | Só testa 200 |

### Por projeto de testes

| Critério | Bom ✅ | Ruim ❌ |
|----------|--------|--------|
| **Cobertura** | Todos endpoints/fluxos críticos | Metade sem teste |
| **Organização** | 1 spec por módulo, naming consistente | Tudo em 1 arquivo |
| **Config** | Multi-ambiente, .env separados | URL hardcoded |
| **CI/CD** | Pipeline configurado | Só roda manual |
| **Reporting** | HTML report, screenshots on-failure | Só console output |
| **Tags** | @smoke, @regression, @critical | Sem tags |
| **Page Objects** | Seletores encapsulados (E2E) | Seletores espalhados |
| **Fixtures** | Factories/builders de dados | Dados inline repetidos |

## Output

### Relatório de qualidade

```
📋 AUDIT — Qualidade dos Testes
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📊 Score geral: 6.5/10

✅ Pontos fortes:
  • Boa cobertura do módulo auth (login, register, RBAC)
  • Padrão AAA seguido na maioria dos testes
  • Uso adequado de helpers para autenticação

⚠️ Melhorias recomendadas:
  1. 🔴 [Alta] Módulo orders sem nenhum teste
  2. 🔴 [Alta] Testes de payments acessam API real do Stripe
  3. 🟡 [Média] 5 testes com assertions genéricas (toBeTruthy)
  4. 🟡 [Média] Sem cleanup — dados de teste acumulam no banco
  5. 🟢 [Baixa] Sem tags @smoke/@regression — tudo roda junto
  6. 🟢 [Baixa] Screenshots não configurados para falhas

🕳️ Gaps de cobertura:
  • POST /orders — nenhum teste
  • DELETE /users/:id — nenhum teste
  • E2E: Fluxo de checkout não coberto
  • API: Paginação não testada em nenhum endpoint

📝 Ações sugeridas (priorizadas):
  1. Criar testes para orders (CRUD + validações)
  2. Mockar integração com Stripe nos testes de payments
  3. Substituir toBeTruthy() por assertions específicas
  4. Adicionar afterAll com cleanup de dados
  5. Adicionar tags @smoke nos testes críticos
```

### Recomendações de código

Para cada problema encontrado, mostre:
- **Arquivo e linha** onde o problema está
- **Código atual** (o que está)
- **Código sugerido** (como deveria ficar)
- **Justificativa** (por quê mudar)

```
📌 users.api.spec.ts:45
  Atual:   expect(res.body).toBeTruthy()
  Sugerir: expect(res.status).toBe(200)
           expect(res.body).toMatchObject({ id: expect.any(String), name: 'John' })
  Motivo:  toBeTruthy() passa para qualquer valor non-falsy, não valida o contrato
```
