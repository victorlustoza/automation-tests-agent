# Stack Patterns — Guia de Detecção e Recomendação de Frameworks de Teste

## Mapeamento Stack → Framework de Teste Recomendado

### JavaScript / TypeScript

| Stack do projeto | Unitário recomendado | Integração recomendado |
|-----------------|---------------------|----------------------|
| NestJS | Jest (built-in) | Supertest + Jest (TestingModule) |
| Express | Jest ou Vitest | Supertest + Jest |
| Next.js | Jest ou Vitest | Playwright API + Next test utils |
| Fastify | Vitest | Fastify inject() + Vitest |
| React (frontend) | Vitest + Testing Library | Playwright component testing |
| Vue (frontend) | Vitest + Vue Test Utils | Playwright component testing |
| Angular | Jest (ou Karma built-in) | TestBed + HttpClientTestingModule |
| Node.js genérico | Vitest (preferência) ou Jest | Supertest ou node:test |

**Nota sobre Jest vs Vitest:**
- Vitest: mais rápido, ESM nativo, melhor DX, recomendado para novos projetos
- Jest: mais maduro, melhor suporte a NestJS e projetos existentes
- Se o projeto já tem jest.config, mantenha Jest

### Python

| Stack do projeto | Unitário recomendado | Integração recomendado |
|-----------------|---------------------|----------------------|
| FastAPI | pytest + pytest-asyncio | TestClient (httpx) + pytest |
| Django | pytest-django | Django TestCase + APIClient |
| Flask | pytest | Flask test client + pytest |
| Python genérico | pytest | pytest + requests/httpx |

**Mocking em Python:**
- `unittest.mock` (built-in) — sempre disponível
- `pytest-mock` — wrapper mais ergonômico do unittest.mock
- `responses` ou `respx` — mock de requests HTTP

### Java

| Stack do projeto | Unitário recomendado | Integração recomendado |
|-----------------|---------------------|----------------------|
| Spring Boot | JUnit 5 + Mockito | @SpringBootTest + MockMvc |
| Quarkus | JUnit 5 + Mockito | @QuarkusTest + RestAssured |
| Micronaut | JUnit 5 + Mockito | @MicronautTest + HttpClient |
| Java genérico | JUnit 5 + Mockito | JUnit 5 + RestAssured |

**Extras Java:**
- AssertJ — assertions fluentes (recomendado sobre assertEquals)
- Testcontainers — containers Docker para testes de integração com banco
- WireMock — mock de serviços HTTP externos

### C# / .NET

| Stack do projeto | Unitário recomendado | Integração recomendado |
|-----------------|---------------------|----------------------|
| ASP.NET Core | xUnit + Moq (ou NSubstitute) | WebApplicationFactory + xUnit |
| .NET genérico | xUnit + Moq | xUnit + HttpClient |

### Go

| Stack do projeto | Unitário recomendado | Integração recomendado |
|-----------------|---------------------|----------------------|
| Gin / Echo / Fiber | testing + testify | httptest + testify |
| Go genérico | testing + testify | testing + httptest |

### Ruby

| Stack do projeto | Unitário recomendado | Integração recomendado |
|-----------------|---------------------|----------------------|
| Rails | RSpec + FactoryBot | RSpec request specs + FactoryBot |
| Sinatra | RSpec | Rack::Test + RSpec |
| Ruby genérico | RSpec | RSpec + WebMock |

---

## Padrões de Diretório por Linguagem

### Onde colocar testes unitários

```
# JS/TS — Colocated (junto ao arquivo)
src/
  users/
    users.service.ts
    users.service.spec.ts     ← aqui

# JS/TS — Separado
src/users/users.service.ts
tests/unit/users/users.service.spec.ts

# Python — Separado
src/users/service.py
tests/unit/test_users_service.py

# Java — Espelho em src/test
src/main/java/com/app/users/UserService.java
src/test/java/com/app/users/UserServiceTest.java

# Go — Colocated (obrigatório)
internal/users/service.go
internal/users/service_test.go

# Ruby — Separado em spec/
app/services/user_service.rb
spec/services/user_service_spec.rb
```

### Onde colocar testes de integração

```
# JS/TS
tests/integration/users.integration.spec.ts
test/e2e/app.e2e-spec.ts        ← NestJS convention

# Python
tests/integration/test_users_api.py

# Java
src/test/java/com/app/integration/UsersApiIT.java

# Go
internal/users/service_integration_test.go  (com build tag)

# Ruby
spec/requests/users_spec.rb
```

---

## Sinais de Qualidade de Testes Existentes

**Bons sinais (testes bem escritos):**
- Padrão AAA (Arrange-Act-Assert) ou Given-When-Then
- Mocks/stubs para dependências externas
- Nomes descritivos (`should_return_error_when_email_is_invalid`)
- Setup/teardown adequado
- Testes isolados (não dependem de ordem)

**Sinais de alerta (testes frágeis ou ruins):**
- Testes que acessam banco de produção
- Sem mocks (tudo bate em serviço real)
- Testes que dependem de ordem de execução
- Assertions genéricas (`expect(result).toBeTruthy()`)
- Testes que testam implementação, não comportamento
- Sleep/delay hardcoded em vez de waitFor/polling
