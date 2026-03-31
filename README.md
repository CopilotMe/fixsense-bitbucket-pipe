# FixSense Bitbucket Pipe

AI-powered test failure analysis for Bitbucket Pipelines.

## Usage

Add the following step to your `bitbucket-pipelines.yml`:

```yaml
pipelines:
  default:
    - step:
        name: Run Tests
        script:
          - dotnet test --logger "trx" --results-directory test-results
        artifacts:
          - test-results/**
    - step:
        name: FixSense Analysis
        script:
          - pipe: fixsense/fixsense-pipe:0.1.0
            variables:
              FIXSENSE_API_KEY: $FIXSENSE_API_KEY
              RESULTS_PATH: "test-results/**"
```

## Variables

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `FIXSENSE_API_KEY` | Yes | — | API key from [fix-sense.com](https://fix-sense.com) |
| `RESULTS_PATH` | No | `**/*.xml` | Glob pattern for test results |
| `API_URL` | No | `https://fix-sense.com/api/v1/analyze` | API endpoint |

## Supported Formats

- JUnit XML (Playwright, Cypress, Jest, pytest, JUnit)
- TRX (NUnit, xUnit, MSTest)

## Links

- [Documentation](https://fix-sense.com/docs/integrations/bitbucket)
- [Dashboard](https://fix-sense.com/dashboard)
- [GitHub](https://github.com/CopilotMe/fixsense-bitbucket-pipe)
