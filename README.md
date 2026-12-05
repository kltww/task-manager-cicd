# task-manager-cicd

Учебный Spring Boot-проект для лабораторных работ по непрерывной интеграции.
Приложение реализует REST API управления задачами и их приоритетами.

## Технологии

| Компонент | Версия / назначение |
|---|---|
| Java | 21 |
| Spring Boot | 3.5.16 |
| Maven | 3.10.0 |
| JUnit 5 | модульные и интеграционные тесты |
| Maven Surefire | 3.6.1, модульные тесты |
| Maven Failsafe | 3.6.1, интеграционные тесты |
| JaCoCo | 0.8.15, анализ покрытия |
| Jenkins | Declarative Pipeline |
| GitHub Actions | Workflow на `windows-latest` |

## Структура проекта

```text
task-manager-cicd/
├── .github/
│   └── workflows/
│       └── ci.yml
├── docs/
│   └── evidence/
│       └── README.md
├── scripts/
│   └── verify-variant3.ps1
├── src/
│   ├── main/
│   │   ├── java/by/edu/example/taskmanager/
│   │   │   ├── TaskManagerApplication.java
│   │   │   ├── dto/
│   │   │   ├── exception/
│   │   │   ├── model/
│   │   │   ├── service/
│   │   │   └── web/
│   │   └── resources/
│   │       └── application.yml
│   └── test/
│       └── java/by/edu/example/taskmanager/
│           ├── service/TaskServiceTest.java
│           └── web/TaskControllerIT.java
├── Dockerfile
├── Jenkinsfile
├── pom.xml
├── README.md
├── REPORT.md
├── REPORT.html
└── REPORT.docx
```

## REST API

| Метод | Путь | Назначение |
|---|---|---|
| `GET` | `/api/tasks` | Получить все задачи |
| `GET` | `/api/tasks?priority=HIGH` | Фильтр по приоритету `LOW`, `NORMAL`, `HIGH` |
| `GET` | `/api/tasks/{id}` | Получить задачу по идентификатору |
| `POST` | `/api/tasks` | Создать задачу |
| `PATCH` | `/api/tasks/{id}/status` | Изменить статус |
| `PATCH` | `/api/tasks/{id}/priority` | Изменить приоритет |
| `DELETE` | `/api/tasks/{id}` | Удалить задачу |

Пример создания задачи:

```powershell
Invoke-RestMethod -Method Post `
  -Uri http://localhost:8080/api/tasks `
  -ContentType 'application/json; charset=utf-8' `
  -Body '{"title":"Подготовить отчёт","description":"Лабораторная работа","priority":"HIGH"}'
```

## Локальная сборка

Полный жизненный цикл:

```powershell
mvn -B -ntp clean verify
```

Ожидаемый результат: `BUILD SUCCESS`, 14 модульных тестов, 11 интеграционных
тестов, JAR `target/task-manager-cicd-1.0.0.jar`, отчёты Surefire, Failsafe
и JaCoCo.

Раздельный запуск, как в Jenkinsfile:

```powershell
# Только модульные тесты
mvn -B -ntp clean test -DskipITs=true

# Только интеграционные тесты, без повторного запуска модульных
mvn -B -ntp verify -DskipUTs=true -DskipITs=false
```

Готовый вспомогательный скрипт:

```powershell
.\scripts\verify-variant3.ps1
```

Если PowerShell блокирует выполнение локальных скриптов:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\verify-variant3.ps1
```

Скрипт автоматически ищет Maven 3.10.0 в `.tools` рядом с проектом или в
`PATH`. При необходимости путь можно передать явно:

```powershell
.\scripts\verify-variant3.ps1 -Maven C:\path\to\mvn.cmd
```

## Индивидуальное задание, вариант 3

### Лабораторная работа № 1 (Jenkins)

Требование: организовать отдельные этапы для модульных и интеграционных
тестов, не допуская повторного выполнения одних и тех же тестов.

В `Jenkinsfile` используются этапы:

1. `Unit Tests` — `mvn -B -ntp clean test -DskipITs=true`.
   Выполняются только тесты Surefire (`*Test.java`).
2. `Integration Tests` — `mvn -B -ntp verify -DskipUTs=true -DskipITs=false`.
   Surefire отключается свойством `skipUTs` из `pom.xml`, Failsafe выполняет
   только тесты `*IT.java`. На этой же команде формируется JAR.

Разделение обеспечивается настройками `pom.xml`:

```xml
<properties>
    <skipUTs>false</skipUTs>
    <skipITs>false</skipITs>
</properties>
```

* `maven-surefire-plugin` читает `<skipTests>${skipUTs}</skipTests>`;
* `maven-failsafe-plugin` читает `<skipITs>${skipITs}</skipITs>`.

Поэтому модульные тесты не запускаются повторно на этапе интеграционных
тестов, а интеграционные не запускаются на этапе модульных.

### Лабораторная работа № 2 (GitHub Actions)

Требование: добавить отдельную публикацию отчётов Failsafe.

В `.github/workflows/ci.yml` добавлены:

* шаг `Generate Failsafe HTML report` — `mvn surefire-report:failsafe-report-only`;
* отдельный артефакт `failsafe-reports-windows`, содержащий
  `target/failsafe-reports/**` и `target/site/failsafe-report.html`;
* шаг выполняется с `if: always()`, поэтому отчёты сохраняются и при падении
  интеграционных тестов;
* отчёты Surefire и JaCoCo публикуются отдельным артефактом
  `test-reports-windows`.

## Запуск в Jenkins

1. Создать Pipeline-задание.
2. Выбрать `Pipeline script from SCM`.
3. Указать Git-репозиторий и ветку с `Jenkinsfile`.
4. Убедиться, что агент с меткой `windows-java21-agent` находится в состоянии
   `Online` и имеет Java 21, Maven 3.10.0, Git.
5. Запустить `Build Now`.

### Фактический локальный запуск

В ходе работы `Jenkinsfile` был выполнен в локальном Jenkins 2.580.1 на
отдельном JNLP-агенте `windows-java21-agent`:

* сборка `#4` — `SUCCESS`;
* 25 тестов — 25 passed, 0 failed;
* 108 файлов отчётов Surefire/Failsafe/JaCoCo и JAR заархивированы.

Скриншоты и журнал: `docs/evidence/17-jenkins-build-4-agent.png`,
`docs/evidence/18-jenkins-agent-online.png`,
`docs/evidence/19-jenkins-build-4-tests.png`,
`docs/evidence/20-jenkins-build-4-console.log`.

## Запуск в GitHub Actions

1. Отправить проект в GitHub-репозиторий.
2. Убедиться, что файл `.github/workflows/ci.yml` находится в ветке `main`
   или `feature/**`.
3. Workflow запускается при `push`, `pull_request` и вручную через
   `workflow_dispatch`.
4. Скачать артефакты `test-reports-windows`, `failsafe-reports-windows`,
   `task-manager-jar` со страницы запуска.

## Результаты и доказательства

В `Jenkinsfile` настроен триггер `pollSCM('H/2 * * * *')`: после коммита в
ветку `main` Jenkins автоматически опрашивает репозиторий и запускает
Pipeline без ручного нажатия `Build Now`.

После успешной сборки формируются:

```text
target/
├── surefire-reports/TEST-*.xml
├── failsafe-reports/TEST-*.xml
├── site/
│   ├── surefire-report.html
│   ├── failsafe-report.html
│   └── jacoco/index.html
├── jacoco.exec
└── task-manager-cicd-1.0.0.jar
```

Подробный протокол положительных и отрицательных сценариев приведён
в `REPORT.md`.
