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
| `11-jenkins-build-3.png` | Jenkins: страница успешной сборки `#3` |
| `12-jenkins-tests-25.png` | Jenkins: 25 успешно пройденных тестов |
| `13-jenkins-artifacts.png` | Jenkins: архивированные отчёты и JAR |
| `14-jenkins-build-3-console.log` | Полный журнал сборки Jenkins `#3` |
| `15-jenkins-stages.json` | Данные Jenkins API о стадиях сборки `#3` |
| `16-jenkins-test-summary.json` | Сводка результатов тестирования Jenkins `#3` |
| `17-jenkins-build-4-agent.png` | Jenkins: сборка `#4` на отдельном агенте |
| `18-jenkins-agent-online.png` | Jenkins: агент `windows-java21-agent` Online |
| `19-jenkins-build-4-tests.png` | Jenkins: 25 тестов сборки `#4` |
| `20-jenkins-build-4-console.log` | Полный журнал сборки Jenkins `#4` |
| `21-jenkins-build-4-stages.json` | Данные Jenkins API о стадиях сборки `#4` |
| `22-jenkins-build-4-test-summary.json` | Сводка результатов тестирования Jenkins `#4` |
| `23-jenkins-agent.json` | Данные Jenkins API об агенте `windows-java21-agent` |

Журналы получены при локальном выполнении тех же Maven-команд, которые
используют `Jenkinsfile` и `.github/workflows/ci.yml`.
