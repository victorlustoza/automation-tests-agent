# Integração CI/CD

## GitHub Actions

### Smoke tests (em cada PR)
```yaml
name: Smoke Tests
on: pull_request

jobs:
  smoke:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: '20'
          cache: 'npm'
      - run: npm ci
      - run: npx playwright install chromium --with-deps
      - run: npx playwright test --grep @smoke
        env:
          ENV: staging
          BASE_URL: ${{ secrets.STAGING_URL }}
          TEST_USER_EMAIL: ${{ secrets.TEST_USER_EMAIL }}
          TEST_USER_PASSWORD: ${{ secrets.TEST_USER_PASSWORD }}
      - uses: actions/upload-artifact@v4
        if: failure()
        with:
          name: smoke-results
          path: reports/
          retention-days: 7
```

### Regression (merge na main)
```yaml
name: Regression Tests
on:
  push:
    branches: [main, develop]

jobs:
  regression:
    runs-on: ubuntu-latest
    timeout-minutes: 30
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: '20'
          cache: 'npm'
      - run: npm ci
      - run: npx playwright install chromium --with-deps
      - run: npx playwright test
        env:
          ENV: staging
          BASE_URL: ${{ secrets.STAGING_URL }}
          TEST_USER_EMAIL: ${{ secrets.TEST_USER_EMAIL }}
          TEST_USER_PASSWORD: ${{ secrets.TEST_USER_PASSWORD }}
      - uses: actions/upload-artifact@v4
        if: always()
        with:
          name: regression-report
          path: reports/html/
          retention-days: 14
```

### Nightly full suite
```yaml
name: Full Test Suite
on:
  schedule:
    - cron: '0 3 * * *'  # 3am UTC diariamente
  workflow_dispatch:

jobs:
  full:
    runs-on: ubuntu-latest
    timeout-minutes: 45
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: '20'
          cache: 'npm'
      - run: npm ci
      - run: npx playwright install --with-deps
      - run: npx playwright test --retries=1
        env:
          ENV: staging
      - uses: actions/upload-artifact@v4
        if: always()
        with:
          name: full-report-${{ github.run_number }}
          path: reports/
          retention-days: 30
```

---

## GitLab CI

```yaml
stages:
  - smoke
  - regression

smoke:
  stage: smoke
  image: mcr.microsoft.com/playwright:v1.52.0-noble
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
  script:
    - npm ci
    - npx playwright test --grep @smoke
  artifacts:
    when: on_failure
    paths:
      - reports/
    expire_in: 7 days
  variables:
    ENV: staging
    BASE_URL: $STAGING_URL

regression:
  stage: regression
  image: mcr.microsoft.com/playwright:v1.52.0-noble
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
  script:
    - npm ci
    - npx playwright test
  artifacts:
    when: always
    paths:
      - reports/html/
    expire_in: 14 days
```

---

## AWS CodePipeline / CodeBuild

```yaml
# buildspec.yml
version: 0.2
phases:
  install:
    runtime-versions:
      nodejs: 20
    commands:
      - npm ci
      - npx playwright install chromium --with-deps
  build:
    commands:
      - ENV=$ENVIRONMENT npx playwright test --reporter=json,html
artifacts:
  files:
    - reports/**/*
  discard-paths: no
```

---

## Docker (para CI genérico)

```dockerfile
FROM mcr.microsoft.com/playwright:v1.52.0-noble

WORKDIR /tests
COPY package*.json ./
RUN npm ci
COPY . .

CMD ["npx", "playwright", "test"]
```

```yaml
# docker-compose.test.yml
services:
  tests:
    build: .
    environment:
      - ENV=staging
      - BASE_URL=${STAGING_URL}
      - TEST_USER_EMAIL=${TEST_USER_EMAIL}
      - TEST_USER_PASSWORD=${TEST_USER_PASSWORD}
    volumes:
      - ./reports:/tests/reports
```

Executar:
```bash
docker compose -f docker-compose.test.yml run --rm tests
```
