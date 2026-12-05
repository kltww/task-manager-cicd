# Отчёт по лабораторным работам № 1 и № 2

## Разработка и настройка CI-конвейера Java-приложения

**Проект:** `task-manager-cicd`  
**Индивидуальный вариант:** № 3  
**Тема ЛР № 1:** CI-конвейер Java-приложения с использованием Jenkins  
**Тема ЛР № 2:** CI-конвейер Java-приложения с использованием GitHub Actions  
**Дата выполнения:** 05.12.2026

---

## 1. Исходные данные и постановка задачи

В работе используется учебный Spring Boot-проект `task-manager-cicd` с REST API
управления задачами. Проект содержит 14 модульных тестов (`TaskServiceTest`)
и 11 интеграционных тестов (`TaskControllerIT`), всего 25 тестов.

Индивидуальное задание варианта № 3:

| Лабораторная работа | Требование варианта № 3 |
|---|---|
| ЛР № 1 (Jenkins) | Организовать отдельные этапы для модульных и интеграционных тестов, не допуская повторного выполнения одних и тех же тестов |
| ЛР № 2 (GitHub Actions) | Добавить отдельную публикацию отчётов Failsafe |

Дополнительно в рамках повышения качества конвейера реализованы:

- формирование отдельных HTML-отчётов Surefire и Failsafe;
- публикация JAR только при успешной сборке;
- отдельный артефакт с отчётами Failsafe, сохраняемый даже при падении
  интеграционных тестов;
- необязательное Docker-задание с проверкой готовности REST API;
- контроль отсутствия отчётов: шаги не «молчат», а выводят диагностическое
  сообщение, если ожидаемый каталог не сформирован.

---

## 2. Используемое окружение

| Компонент | Значение |
|---|---|
| ОС локальной проверки | Windows 11 |
| ОС целевого Jenkins Agent | Windows 10 |
| JDK локальной проверки | Eclipse Temurin 25.0.5 |
| Целевая версия Java проекта | 21 (`maven.compiler.release=21`) |
| JDK в GitHub Actions | Temurin 21 |
| Maven | Apache Maven 3.10.0 |
| Spring Boot | 3.5.16 |
| JUnit | JUnit 5 |
| Surefire | 3.6.1 |
| Failsafe | 3.6.1 |
| JaCoCo | 0.8.15 |
| Jenkins локального запуска | 2.580.1, `http://localhost:8888`, отдельный JNLP-агент `windows-java21-agent` |
| Jenkins целевого стенда | 2.580.1, отдельный агент `windows-java21-agent` |
| GitHub Actions runner | `windows-latest` |
| Система контроля версий | Git |

> Примечание. В ходе работы удалось поднять локальный Jenkins 2.580.1,
> подключить отдельный JNLP-агент `windows-java21-agent` и выполнить
> `Jenkinsfile` из Git-репозитория. Финальная сборка `#4` прошла на этом
> агенте: `SUCCESS`, 25 тестов. GitHub Actions требует GitHub-hosted Windows
> runner и репозиторий на GitHub, поэтому workflow проверен синтаксически и
> эквивалентными локальными Maven-командами.

---

## 3. Структура проекта

```text
task-manager-cicd/
├── .github/
│   └── workflows/
│       └── ci.yml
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
│   │   └── resources/application.yml
│   └── test/
│       └── java/by/edu/example/taskmanager/
│           ├── service/TaskServiceTest.java
│           └── web/TaskControllerIT.java
├── Dockerfile
├── Jenkinsfile
├── pom.xml
├── README.md
└── REPORT.md
```

---

## 4. Выполнение варианта № 3 в лабораторной работе № 1 (Jenkins)

### 4.1. Идея решения

В базовом варианте использовалась одна команда:

```text
mvn -B -ntp clean verify
```

Она последовательно запускает и модульные, и интеграционные тесты. Если
разделить проверку на два этапа неправильно, например выполнить:

```text
mvn clean test
mvn clean verify
```

то модульные тесты будут выполнены дважды: первый раз командой `test`,
второй — внутри `verify`. Это нарушает требование варианта.

В проекте разделение выполнено через свойства Maven:

```xml
<properties>
    <skipUTs>false</skipUTs>
    <skipITs>false</skipITs>
</properties>
```

- `maven-surefire-plugin` читает `<skipTests>${skipUTs}</skipTests>`;
- `maven-failsafe-plugin` читает `<skipITs>${skipITs}</skipITs>`.

Дополнительно Surefire исключает интеграционные тесты по имени:

```xml
<excludes>
    <exclude>**/IT*.java</exclude>
    <exclude>**/*IT.java</exclude>
    <exclude>**/*ITCase.java</exclude>
</excludes>
```

Failsafe, наоборот, включает только их:

```xml
<includes>
    <include>**/IT*.java</include>
    <include>**/*IT.java</include>
    <include>**/*ITCase.java</include>
</includes>
```

### 4.2. Этапы Jenkinsfile

| Этап | Команда | Что выполняется |
|---|---|---|
| `Checkout` | `checkout scm` | Получение исходного кода |
| `Toolchain` | `java -version`, `mvn -version`, `git --version` | Проверка окружения агента |
| `Unit Tests` | `mvn -B -ntp clean test -DskipITs=true` | Только модульные тесты Surefire |
| `Integration Tests` | `mvn -B -ntp verify -DskipUTs=true -DskipITs=false` | Только интеграционные тесты Failsafe; Surefire пропускается |
| `Generate Reports` | `surefire-report:report-only`, `surefire-report:failsafe-report-only`, `jacoco:report` | HTML-отчёты |

Принципиальные моменты:

1. `clean` выполняется только на этапе `Unit Tests`.
2. На этапе `Integration Tests` команда `clean` **не используется**, поэтому
   уже скомпилированные классы и отчёты Surefire не удаляются.
3. В команде интеграционных тестов `-DskipUTs=true` отключает Surefire.
4. Failsafe запускает только `*IT.java`.
5. Повторного выполнения модульных тестов нет.

### 4.3. Доказательство отсутствия повторного запуска

Первый этап:

```text
[INFO] Running by.edu.example.taskmanager.service.TaskServiceTest
[INFO] Tests run: 14, Failures: 0, Errors: 0, Skipped: 0
[INFO] BUILD SUCCESS
```

Второй этап:

```text
[INFO] --- surefire:3.6.1:test (default-test) @ task-manager-cicd ---
[INFO] Tests are skipped.

[INFO] --- failsafe:3.6.1:integration-test (default) @ task-manager-cicd ---
[INFO] Running by.edu.example.taskmanager.web.TaskControllerIT
[INFO] Tests run: 11, Failures: 0, Errors: 0, Skipped: 0
[INFO] BUILD SUCCESS
```

Строка `Tests are skipped.` относится к Surefire: модульные тесты на втором
этапе не выполняются. Failsafe выполняет ровно 11 интеграционных тестов.
Итого 14 + 11 = 25 тестов, каждый тест выполнен один раз.

### 4.4. Публикация результатов в Jenkins

В блоке `post { always { ... } }`:

```groovy
junit(
    allowEmptyResults: true,
    testResults: 'target/surefire-reports/TEST-*.xml,target/failsafe-reports/TEST-*.xml'
)
archiveArtifacts(
    artifacts: 'target/surefire-reports/**,target/failsafe-reports/**,target/site/**,target/jacoco.exec',
    allowEmptyArchive: true
)
```

JAR архивируется только при успехе:

```groovy
post {
    success {
        archiveArtifacts(
            artifacts: 'target/task-manager-cicd-1.0.0.jar',
            fingerprint: true
        )
    }
}
```

---

## 5. Выполнение варианта № 3 в лабораторной работе № 2 (GitHub Actions)

### 5.1. Что добавлено

В `.github/workflows/ci.yml` добавлены три элемента, связанные с Failsafe:

1. Шаг формирования HTML-отчёта:

```yaml
- name: Generate Failsafe HTML report
  if: always()
  shell: pwsh
  run: |
    if (Test-Path 'target/failsafe-reports') {
      mvn -B -ntp surefire-report:failsafe-report-only -DoutputName=failsafe-report
      if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
      }
    } else {
      Write-Host 'Failsafe reports are absent.'
    }
```

2. Отдельный артефакт только с отчётами Failsafe:

```yaml
- name: Upload Failsafe reports
  if: always()
  uses: actions/upload-artifact@v7
  with:
    name: failsafe-reports-windows
    path: |
      target/failsafe-reports/**
      target/site/failsafe-report.html
    if-no-files-found: warn
    retention-days: 7
```

3. Отчёты Surefire и JaCoCo вынесены в отдельный артефакт
   `test-reports-windows`:

```yaml
- name: Upload Surefire and coverage reports
  if: always()
  uses: actions/upload-artifact@v7
  with:
    name: test-reports-windows
    path: |
      target/surefire-reports/**
      target/site/surefire-report.html
      target/site/jacoco/**
    if-no-files-found: warn
    retention-days: 7
```

### 5.2. Почему `if: always()`

Шаг публикации выполняется даже при падении интеграционных тестов. Это важно:
именно при ошибке отчёт Failsafe особенно нужен для диагностики. Если бы шаг
имел стандартное условие `success()`, то при падении Failsafe отчёт бы
терялся.

При этом `if-no-files-found: warn` не скрывает отсутствие отчётов: GitHub
Actions выводит предупреждение, а шаг формирования HTML-отчёта печатает
`Failsafe reports are absent.`. Это осознанная диагностическая реакция, а не
молчаливое «успешное» завершение.

### 5.3. Итоговые артефакты GitHub Actions

| Артефакт | Содержимое | Условие |
|---|---|---|
| `test-reports-windows` | Surefire XML + Surefire HTML + JaCoCo HTML | `always()` |
| `failsafe-reports-windows` | Failsafe XML + Failsafe HTML | `always()` |
| `task-manager-jar` | Исполняемый JAR | `success()` |

---

## 6. Положительный сценарий: результаты локальной проверки

### 6.1. Полная сборка

Команда:

```text
mvn -B -ntp clean verify
```

Результат:

```text
[INFO] Tests run: 14, Failures: 0, Errors: 0, Skipped: 0
[INFO] Tests run: 11, Failures: 0, Errors: 0, Skipped: 0
[INFO] BUILD SUCCESS
```

Итог: **25 тестов, 0 ошибок, 0 падений, 0 пропусков**.

### 6.2. Раздельный запуск

| Шаг | Команда | Результат |
|---|---|---|
| Модульные тесты | `mvn -B -ntp clean test -DskipITs=true` | 14 тестов, BUILD SUCCESS |
| Интеграционные тесты | `mvn -B -ntp verify -DskipUTs=true -DskipITs=false` | Surefire: `Tests are skipped`; Failsafe: 11 тестов, BUILD SUCCESS |

### 6.3. Сформированные отчёты

| Файл | Назначение |
|---|---|
| `target/surefire-reports/TEST-by.edu.example.taskmanager.service.TaskServiceTest.xml` | XML-отчёт модульных тестов |
| `target/failsafe-reports/TEST-by.edu.example.taskmanager.web.TaskControllerIT.xml` | XML-отчёт интеграционных тестов |
| `target/site/surefire-report.html` | HTML-отчёт модульных тестов |
| `target/site/failsafe-report.html` | HTML-отчёт интеграционных тестов |
| `target/site/jacoco/index.html` | HTML-отчёт покрытия JaCoCo |
| `target/jacoco.exec` | Данные покрытия |

### 6.4. Покрытие кода JaCoCo

По данным `target/site/jacoco/jacoco.csv`:

| Метрика | Покрыто | Всего | Процент |
|---|---:|---:|---:|
| Инструкции | 466 | 505 | 92,3 % |
| Ветвления | 24 | 34 | 70,6 % |
| Строки | 96 | 104 | 92,3 % |
| Методы | 38 | 41 | 92,7 % |
| Классы | 13 | 13 | 100 % |

Покрытие не является самоцелью: 100 % покрытия строк не гарантирует
отсутствия дефектов. Однако в данном проекте высокое покрытие подтверждает,
что тесты действительно выполняют бизнес-логику и HTTP-контроллер.

### 6.5. Исполняемый JAR

| Параметр | Значение |
|---|---|
| Файл | `target/task-manager-cicd-1.0.0.jar` |
| Размер | 22 683 730 байт |
| SHA-256 | `8CA33CD6DB56FFE2CA5C0BEBBD52CE5527E0279E0CFD5DCA44E72EAA0241CAE6` |

### 6.6. Проверка запуска приложения

JAR запущен командой `java -jar target/task-manager-cicd-1.0.0.jar`.
Приложение стартовало на порту 8080.

| Запрос | Код ответа |
|---|---|
| `GET /api/tasks` | 200 |
| `POST /api/tasks` с корректным JSON | 201 |
| `GET /api/tasks/1` | 200 |
| `GET /api/tasks?priority=HIGH` | 200 |
| `GET /api/tasks?priority=URGENT` | 400 |
| `GET /api/tasks/999999` | 404 |

Пример созданной задачи:

```json
{
  "id": 1,
  "title": "HTTP check",
  "description": "runtime",
  "status": "NEW",
  "priority": "HIGH",
  "createdAt": "2026-12-05T19:59:40.301229900Z"
}
```

### 6.7. Фактический запуск в Jenkins

Локально был поднят Jenkins 2.580.1 по адресу `http://localhost:8888`.
Задание `Task-Manager-Priority-CI` настроено как `Pipeline script from SCM`:
источник — локальный Git-репозиторий проекта, ветка `main`, `Script Path =
Jenkinsfile`.

Сначала Pipeline был проверен на built-in node (сборка `#3`), а затем был
настроен отдельный JNLP-агент `windows-java21-agent` с меткой
`windows-java21-agent`. Метка с built-in node была снята, после чего сборка
`#4` выполнилась уже на отдельном агенте.

| Сборка | Узел | Статус | Тесты | Длительность |
|---|---|---|---|---|
| `#3` | built-in node | `SUCCESS` | 25 passed | 1 мин 23 с |
| `#4` | `windows-java21-agent` | `SUCCESS` | 25 passed, 0 failed | 1 мин 16 с |

Результат финальной сборки `#4` на агенте:

```text
Running on windows-java21-agent in ...\agent-work\workspace\Task-Manager-Priority-CI
...
[INFO] Tests run: 14, Failures: 0, Errors: 0, Skipped: 0
[INFO] BUILD SUCCESS
...
[INFO] Tests are skipped.
...
[INFO] Tests run: 11, Failures: 0, Errors: 0, Skipped: 0
[INFO] BUILD SUCCESS
...
Recording test results
Archiving artifacts
Finished: SUCCESS
```

| Показатель | Значение |
|---|---|
| Номер сборки | `#4` |
| Узел | `windows-java21-agent` |
| Статус | `SUCCESS` |
| Длительность | 76,5 с |
| Результаты тестов | 25 passed, 0 failed, 0 skipped |
| Артефакты | 108 файлов: `failsafe-reports`, `site`, `surefire-reports`, `jacoco.exec`, JAR 21,63 MiB |

Скриншоты финальной сборки на агенте:

- `docs/evidence/17-jenkins-build-4-agent.png` — страница успешной сборки;
- `docs/evidence/18-jenkins-agent-online.png` — агент `windows-java21-agent` в состоянии Online;
- `docs/evidence/19-jenkins-build-4-tests.png` — 25 успешных тестов.

![Сборка Jenkins #4 на агенте](docs/evidence/17-jenkins-build-4-agent.png)

![Агент windows-java21-agent Online](docs/evidence/18-jenkins-agent-online.png)

![Результаты тестирования сборки #4](docs/evidence/19-jenkins-build-4-tests.png)

Дополнительно сохранены скриншоты первой проверки на built-in node:
`docs/evidence/11-jenkins-build-3.png`,
`docs/evidence/12-jenkins-tests-25.png`,
`docs/evidence/13-jenkins-artifacts.png`.

Полные журналы сборок: `docs/evidence/14-jenkins-build-3-console.log` и
`docs/evidence/20-jenkins-build-4-console.log`.

#### Диагностика, выполненная при локальном запуске

| Сборка | Ошибка | Причина | Решение |
|---|---|---|---|
| `#1` | `Checkout of Git remote ... aborted because it references a local directory` | Jenkins Git Plugin по умолчанию запрещает локальные checkout | Запуск с `-Dhudson.plugins.git.GitSCM.ALLOW_LOCAL_CHECKOUT=true` |
| `#2` | `"mvn" не является внутренней или внешней командой` | В PATH процесса Jenkins не было Maven | Добавлен `...\.tools\apache-maven-3.10.0\bin` в PATH, Jenkins перезапущен |
| `#3` | — | — | `SUCCESS` на built-in node, 25 тестов |
| `#4` | — | — | `SUCCESS` на `windows-java21-agent`, 25 тестов |

Этот пример показывает различие между ошибкой конфигурации Jenkins и ошибкой
приложения: в `#1` и `#2` Java-код и тесты были корректны, проблема была в
окружении CI.

---

## 7. Отрицательные сценарии и диагностика

### 7.1. Сценарий № 1. Неуспешный модульный тест

**Что изменено:** в `TaskServiceTest` ожидаемое значение приоритета заменено
с `NORMAL` на `LOW`.

**Команда:**

```text
mvn -B -ntp clean test -DskipITs=true
```

**Фактический результат:**

```text
[ERROR] Tests run: 14, Failures: 1, Errors: 0, Skipped: 0
[ERROR] TaskServiceTest.createAssignsIdNormalizesTextAndDefaultsPriority:30
        expected: <LOW> but was: <NORMAL>
[ERROR] BUILD FAILURE
[ERROR] Failed to execute goal ...maven-surefire-plugin...: There are test failures.
```

**Диагностика:** ошибка находится на этапе `Unit Tests`, в модульном тесте.
Maven завершился с ненулевым кодом, поэтому Jenkins остановит Pipeline и не
перейдёт к `Integration Tests`. Блок `post { always { ... } }` при этом
опубликует уже сформированные XML-отчёты Surefire.

**Исправление:** возвращено ожидаемое значение `NORMAL`; повторный запуск
дал 14 успешных тестов.

### 7.2. Сценарий № 2. Неуспешный интеграционный тест

**Что изменено:** в `TaskControllerIT` ожидаемое значение приоритета заменено
с `NORMAL` на `LOW`.

**Команды:**

```text
mvn -B -ntp clean test -DskipITs=true
mvn -B -ntp verify -DskipUTs=true -DskipITs=false
```

**Фактический результат:**

```text
[INFO] --- surefire:3.6.1:test (default-test) ---
[INFO] Tests are skipped.

[ERROR] Tests run: 11, Failures: 1, Errors: 0, Skipped: 0
[ERROR] TaskControllerIT.createAndReadTaskThroughHttp:43
        expected: <LOW> but was: <NORMAL>
[ERROR] BUILD FAILURE
[ERROR] Failed to execute goal ...maven-failsafe-plugin:3.6.1:verify...
```

**Диагностика:** модульные тесты прошли, интеграционный тест упал. Это
подтверждает, что этапы действительно разделены: ошибка в `*IT.java` не
маскируется модульными тестами. Failsafe сформировал XML-отчёт с информацией
о падении, который затем публикуется в Jenkins и отдельным артефактом в
GitHub Actions.

**Исправление:** возвращено ожидаемое значение `NORMAL`; повторный запуск
дал 11 успешных интеграционных тестов.

### 7.3. Сценарий № 3. Отсутствует отчёт Failsafe

**Проверка:**

```powershell
Test-Path .\target\failsafe-reports
Test-Path .\target\site\failsafe-report.html
```

Если каталог отсутствует, в GitHub Actions шаг формирования отчёта выводит:

```text
Failsafe reports are absent.
```

а шаг загрузки артефакта завершается с предупреждением `if-no-files-found:
warn`. Это контролируемое поведение: Pipeline не должен считать отсутствие
отчёта нормальным результатом, но и не должен терять остальные артефакты.

В Jenkins аналогичная ситуация видна по `junit(allowEmptyResults: true)`:
сборка может не упасть только из-за отсутствия XML, поэтому наличие и
содержимое отчётов нужно проверять отдельно.

### 7.4. Сценарий № 4. Неверный путь к JAR

**Что изменено:** в `archiveArtifacts` временно указан неверный путь
`target/incorrect-name.jar`.

**Ожидаемое поведение:** Jenkins не находит файл и сообщает об ошибке
архивирования. Проверка фактического имени:

```powershell
Get-ChildItem .\target\*.jar
```

**Исправление:** путь возвращён на
`target/task-manager-cicd-1.0.0.jar`.

---

## 8. Протокол проверки

### 8.1. Положительные сценарии

| № | Действие | Ожидаемый результат | Фактический результат |
|---|---|---|---|
| 1 | `mvn -B -ntp clean verify` | BUILD SUCCESS, 25 тестов | Выполнено |
| 2 | `mvn -B -ntp clean test -DskipITs=true` | 14 модульных тестов | Выполнено |
| 3 | `mvn -B -ntp verify -DskipUTs=true -DskipITs=false` | Surefire пропущен, 11 интеграционных тестов | Выполнено |
| 4 | Проверка `target/surefire-reports` | XML-отчёт существует | Выполнено |
| 5 | Проверка `target/failsafe-reports` | XML-отчёт существует | Выполнено |
| 6 | Проверка `target/site/jacoco/index.html` | HTML-отчёт существует | Выполнено |
| 7 | Проверка JAR | Файл существует, SHA-256 вычисляется | Выполнено |
| 8 | Запуск JAR и REST-запросы | 200/201/400/404 по сценариям | Выполнено |
| 9 | Проверка YAML workflow | Синтаксис корректен | Выполнено (`js-yaml`) |
| 10 | Запуск `Jenkinsfile` в Jenkins | Сборка SUCCESS, 25 тестов | Выполнено, сборка `#4` на `windows-java21-agent` |

### 8.2. Отрицательные сценарии

| № | Контролируемая ошибка | Проявление | Диагностика |
|---|---|---|---|
| 1 | Неверное ожидание в модульном тесте | `Unit Tests` → BUILD FAILURE, 1 failure | Surefire XML, сообщение `expected: <LOW> but was: <NORMAL>` |
| 2 | Неверное ожидание в интеграционном тесте | `Integration Tests` → BUILD FAILURE, 1 failure | Failsafe XML, Surefire `Tests are skipped` |
| 3 | Отсутствует каталог Failsafe-отчётов | Предупреждение, сообщение `Failsafe reports are absent.` | Проверка `Test-Path` |
| 4 | Неверный путь к JAR | Ошибка/предупреждение архивирования | Сверка с `Get-ChildItem target/*.jar` |
| 5 | Локальный Git checkout запрещён | `Checkout ... aborted because it references a local directory` | `-Dhudson.plugins.git.GitSCM.ALLOW_LOCAL_CHECKOUT=true` |
| 6 | Maven отсутствует в PATH Jenkins | `"mvn" не является внутренней или внешней командой` | Добавление Maven `bin` в PATH процесса Jenkins |

---

## 9. Запуск на учебном стенде

> Локальный запуск Jenkins уже выполнен: сборка `#4` на отдельном агенте
> `windows-java21-agent` завершилась `SUCCESS`, 25 тестов прошли, отчёты и JAR
> заархивированы. Ниже приведена последовательность для воспроизведения на
> учебном стенде.

### 9.1. Jenkins

1. Убедиться, что Jenkins доступен по адресу `http://localhost:8888`.
2. Проверить, что агент `windows-java21-agent` имеет статус `Online`.
3. Проверить на агенте `java -version`, `mvn -version`, `git --version`.
4. Создать Pipeline-задание `Task-Manager-Priority-CI`.
5. Выбрать `Pipeline script from SCM`, указать Git-репозиторий и ветку.
6. Указать `Script Path = Jenkinsfile`.
7. Запустить `Build Now`.
8. Проверить этапы `Unit Tests`, `Integration Tests`, `Generate Reports`.
9. Открыть результаты JUnit, отчёты Surefire/Failsafe и JaCoCo.
10. Скачать JAR из раздела Artifacts.

### 9.2. GitHub Actions

1. Отправить проект в GitHub-репозиторий.
2. Убедиться, что `.github/workflows/ci.yml` находится в ветке `main` или
   `feature/**`.
3. Выполнить `push` или создать Pull Request в `main`.
4. При необходимости запустить вручную через `workflow_dispatch`.
5. Скачать артефакты `test-reports-windows`, `failsafe-reports-windows`,
   `task-manager-jar`.

---

## 10. Ответы на контрольные вопросы (кратко)

**Что такое непрерывная интеграция?**  
Практика регулярной автоматической сборки и проверки изменений кода при
каждом коммите, позволяющая рано обнаруживать дефекты интеграции.

**Чем CI отличается от Continuous Delivery?**  
CI автоматически проверяет изменения и формирует результаты сборки. Continuous
Delivery дополнительно готовит проверенную версию к выпуску. Continuous
Deployment автоматически развёртывает её без ручного подтверждения.

**Какую роль выполняет Jenkins Controller?**  
Предоставляет веб-интерфейс, хранит конфигурации, планирует задания,
распределяет их по агентам и хранит результаты.

**Для чего используется Jenkins Agent?**  
Это вычислительный узел, на котором фактически выполняются команды сборки,
тестов и упаковки.

**Что такое Executor и Workspace?**  
Executor — слот выполнения задания на узле. Workspace — рабочий каталог
задания, где размещаются исходники, классы, отчёты и артефакты.

**Чем Declarative Pipeline отличается от Scripted Pipeline?**  
Declarative использует фиксированную структуру блоков (`pipeline`, `agent`,
`stages`, `post`), Scripted — свободный Groovy-сценарий.

**Почему для Windows Agent используется `bat`?**  
Потому что команды выполняются в Windows-окружении, а `sh` предназначен для
Unix-подобных систем.

**Чем Surefire отличается от Failsafe?**  
Surefire запускает модульные тесты на фазе `test` (по умолчанию `*Test.java`).
Failsafe запускает интеграционные тесты на фазах `integration-test` и
`verify` (по умолчанию `*IT.java`).

**Почему применяется `mvn clean verify`?**  
`clean` удаляет старые результаты, `verify` проходит жизненный цикл до
проверки интеграционных тестов и формирования JAR.

**Для чего используется JaCoCo?**  
Для сбора данных о покрытии кода тестами и формирования HTML/XML/CSV-отчётов.

**Что такое артефакт сборки?**  
Файл или набор файлов, сохраняемый как результат выполнения задания: JAR,
XML/HTML-отчёты, диагностические материалы.

**Почему отчёты публикуются с `if: always()`?**  
Чтобы сохранить результаты тестирования даже при падении сборки; именно тогда
они особенно нужны для диагностики.

**Почему JAR публикуется только при `success()`?**  
JAR после неуспешных тестов не должен восприниматься как проверенный
результат сборки.

**Почему нельзя хранить секреты в YAML/Jenkinsfile?**  
Они попадают в репозиторий и журналы. Нужно использовать GitHub Secrets,
Jenkins Credentials и переменные окружения.

---

## 11. Выводы

В ходе работы:

1. Разработан и проверен CI-конвейер Java-приложения на базе Spring Boot,
   Maven, JUnit, Surefire, Failsafe и JaCoCo.
2. Для варианта № 3 ЛР № 1 реализованы отдельные этапы `Unit Tests` и
   `Integration Tests`. Повторный запуск модульных тестов исключён: на этапе
   интеграционных тестов Surefire пропускается (`Tests are skipped`), а
   Failsafe выполняет только `*IT.java`.
3. Для варианта № 3 ЛР № 2 реализована отдельная публикация отчётов Failsafe:
   HTML-отчёт, отдельный артефакт `failsafe-reports-windows` и сохранение
   отчётов при неуспешной сборке.
4. Подтверждена работоспособность полного цикла: 25 тестов, BUILD SUCCESS,
   JAR, отчёты Surefire/Failsafe/JaCoCo, покрытие строк 92,3 %.
5. Выполнен фактический запуск `Jenkinsfile` в локальном Jenkins 2.580.1:
   сборка `#4` на отдельном агенте `windows-java21-agent` завершилась
   `SUCCESS`, 25 тестов прошли, 108 файлов отчётов и JAR заархивированы.
   При этом были диагностированы и устранены две ошибки окружения CI: запрет
   локального Git checkout и отсутствие Maven в PATH.
6. Проверены положительные и отрицательные сценарии; для каждого определены
   признак ошибки, источник диагностики и способ устранения.
7. Показано, что разделение тестовых этапов не только выполняет требование
   варианта, но и улучшает диагностику: ошибка модульного теста не смешивается
   с ошибкой интеграционного, а отчёты обоих видов сохраняются отдельно.

---

## Приложение А. Основные команды

```powershell
# Полная проверка
mvn -B -ntp clean verify

# Только модульные тесты
mvn -B -ntp clean test -DskipITs=true

# Только интеграционные тесты
mvn -B -ntp verify -DskipUTs=true -DskipITs=false

# HTML-отчёты
mvn -B -ntp surefire-report:report-only -DoutputName=surefire-report
mvn -B -ntp surefire-report:failsafe-report-only -DoutputName=failsafe-report
mvn -B -ntp jacoco:report

# Проверка JAR
Get-ChildItem .\target\*.jar
Get-FileHash .\target\task-manager-cicd-1.0.0.jar -Algorithm SHA256

# Проверка отчётов
Test-Path .\target\surefire-reports
Test-Path .\target\failsafe-reports
Test-Path .\target\site\jacoco\index.html
```

## Приложение Б. Файлы конфигурации

- `Jenkinsfile` — Declarative Pipeline для Jenkins.
- `.github/workflows/ci.yml` — Workflow для GitHub Actions.
- `pom.xml` — зависимости, Surefire, Failsafe, JaCoCo.
- `scripts/verify-variant3.ps1` — локальная проверка раздельного запуска.
