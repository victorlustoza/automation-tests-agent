---
name: repo-analyzer
description: >
  Mapeia a estrutura, tech stack, módulos, endpoints e dependências de qualquer repositório.
  Use esta skill sempre que o usuário fornecer um caminho de repositório, pedir para "analisar",
  "mapear", "ler", "escanear" ou "entender" um projeto. É o pré-requisito para todas as outras
  skills e agents deste toolkit — sempre execute primeiro. Aciona para: "analisar repo",
  "qual o stack", "mapear projeto", "ler repositório", "escanear código", ou quando um path
  de diretório com código-fonte é fornecido. Também aciona se o usuário quer gerar testes mas
  o repo ainda não foi mapeado.
---

# Skill: Repository Analyzer

Analisa qualquer repositório local para extrair tudo que é necessário à geração de testes.
Fluxo: **Detectar stack → Mapear estrutura → Identificar endpoints → Classificar testabilidade → Relatório.**

---

## Scripts disponíveis

- `<SKILL_DIR>/scripts/detect-stack.sh <repo_path>` — Detecta linguagem, framework, test framework
- `<SKILL_DIR>/scripts/analyze-repo.sh <repo_path>` — Mapeamento completo (tree, modules, routes, models, tests)

## Referências

- `<SKILL_DIR>/references/stack-patterns.md` — Mapeamento stack → framework de teste recomendado

---

## Fluxo

### 1. Detectar Stack

```bash
bash <SKILL_DIR>/scripts/detect-stack.sh /caminho/do/repo
```

Retorna JSON:
```json
{
  "language": "typescript",
  "framework": "nestjs",
  "test_framework": "jest",
  "package_manager": "npm",
  "has_tests": true,
  "test_dir": "test",
  "config_files": ["jest.config.ts", "tsconfig.json"]
}
```

### 2. Mapear Estrutura

```bash
bash <SKILL_DIR>/scripts/analyze-repo.sh /caminho/do/repo
```

Retorna: tree, entry points, modules, API routes, models, existing tests, dependencies, infra/CI.

### 3. Classificar Testabilidade

Com base no mapeamento, classifique:

| Prioridade | Para testes de API | Para testes E2E |
|-----------|-------------------|----------------|
| **Alta** | Auth endpoints, CRUD principal, regras de negócio | Login flow, CRUD via UI, checkout |
| **Média** | Listagem/paginação, uploads, webhooks | Navegação, filtros, formulários |
| **Baixa** | Health check, endpoints estáticos | Páginas informativas |

### 4. Relatório

Apresente ao usuário:
```
📦 Repositório: nome-do-projeto
🔧 Stack: TypeScript + NestJS
📡 Endpoints encontrados: 24
📁 Módulos: auth, users, orders, payments, products
✅ Testes existentes: 8 arquivos
❌ Sem cobertura: orders, payments

Recomendação:
  → API Tests: auth (login/register), orders (CRUD), payments (process/refund)
  → E2E Tests: login flow, criar pedido, realizar pagamento
```

### 5. Salvar análise

Salve em `/tmp/repo-analysis.json` para consumo pelos agents e outras skills.

---

## Leitura inteligente de código

1. **Entry points primeiro** (main, index, app) → entender bootstrap
2. **Seguir imports** → mapear dependências
3. **Ler controllers/handlers** → extrair contratos de API (rotas, DTOs, status codes)
4. **Ler services** → entender regras de negócio
5. **Ler models/entities** → entender estrutura de dados

Para repos grandes, leia seletivamente — foque nos módulos que o usuário quer testar.
