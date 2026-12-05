# Доказательства выполнения

В этом каталоге сохранены журналы локальной проверки проекта.

| Файл | Что подтверждает |
|---|---|
| `01-full-build-success.log` | Полная сборка `mvn -B -ntp clean verify`: 14 модульных + 11 интеграционных тестов, BUILD SUCCESS |
| `02-unit-stage.log` | Этап `Unit Tests`: только 14 тестов Surefire |
| `03-integration-stage.log` | Этап `Integration Tests`: Surefire `Tests are skipped`, Failsafe 11 тестов |
| `04-negative-unit.log` | Негативный сценарий: падение модульного теста, BUILD FAILURE |
| `05-negative-integration.log` | Негативный сценарий: падение интеграционного теста, модульные тесты пропущены |
| `06-runtime-app.log` | Запуск исполняемого JAR и старт приложения на порту 8080 |
| `07-surefire-report.log` | Формирование HTML-отчёта Surefire |
| `08-failsafe-report.log` | Формирование HTML-отчёта Failsafe |
| `09-jacoco-report.log` | Формирование HTML-отчёта JaCoCo |
| `10-script-verify.log` | Проверка вспомогательного скрипта `scripts/verify-variant3.ps1` |

Журналы получены при локальном выполнении тех же Maven-команд, которые
используют `Jenkinsfile` и `.github/workflows/ci.yml`.
