pipeline {
    /*
     * Лабораторная работа № 1. Индивидуальное задание, вариант 3.
     *
     * Требование варианта:
     *   организовать отдельные этапы для модульных и интеграционных тестов,
     *   не допуская повторного выполнения одних и тех же тестов.
     *
     * Модульные тесты выполняются только на этапе Unit Tests командой mvn test.
     * Интеграционные тесты выполняются только на этапе Integration Tests
     * командой mvn verify с отключением Surefire через -DskipUTs=true.
     */

    agent {
        label 'windows-java21-agent'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
        timeout(time: 45, unit: 'MINUTES')
    }

    stages {
        stage('Checkout') {
            steps {
                echo 'Получение исходного кода из Git'
                checkout scm
            }
        }

        stage('Toolchain') {
            steps {
                echo 'Проверка Java'
                bat 'java -version'
                echo 'Проверка Maven'
                bat 'mvn -version'
                echo 'Проверка Git'
                bat 'git --version'
            }
        }

        stage('Unit Tests') {
            steps {
                echo 'Запуск только модульных тестов Surefire'
                // clean выполняется один раз, чтобы не смешивать результаты
                // предыдущих запусков. Интеграционные тесты здесь не запускаются.
                bat 'mvn -B -ntp clean test -DskipITs=true'
            }
        }

        stage('Integration Tests') {
            steps {
                echo 'Запуск только интеграционных тестов Failsafe'
                // Surefire отключается свойством skipUTs из pom.xml.
                // Повторного выполнения модульных тестов не происходит.
                // На этой же команде формируется исполняемый JAR.
                bat 'mvn -B -ntp verify -DskipUTs=true -DskipITs=false'
            }
        }

        stage('Generate Reports') {
            steps {
                echo 'Формирование HTML-отчёта Surefire'
                bat 'mvn -B -ntp surefire-report:report-only -DoutputName=surefire-report'
                echo 'Формирование HTML-отчёта Failsafe'
                bat 'mvn -B -ntp surefire-report:failsafe-report-only -DoutputName=failsafe-report'
                echo 'Формирование HTML-отчёта JaCoCo'
                bat 'mvn -B -ntp jacoco:report'
            }
        }
    }

    post {
        always {
            /*
             * Публикация XML-отчётов обоих видов тестов.
             * allowEmptyResults не отменяет требование анализировать
             * фактическое наличие отчётов: при отсутствии файлов
             * соответствующая информация будет видна в журнале.
             */
            junit(
                allowEmptyResults: true,
                testResults: 'target/surefire-reports/TEST-*.xml,target/failsafe-reports/TEST-*.xml'
            )

            archiveArtifacts(
                artifacts: 'target/surefire-reports/**,target/failsafe-reports/**,target/site/**,target/jacoco.exec',
                allowEmptyArchive: true
            )
        }

        success {
            echo 'Pipeline выполнен успешно.'
            archiveArtifacts(
                artifacts: 'target/task-manager-cicd-1.0.0.jar',
                fingerprint: true
            )
        }

        failure {
            echo 'Pipeline завершился с ошибкой.'
            echo 'Проверьте Console Output, XML-отчёты Surefire/Failsafe и отчёт JaCoCo.'
        }

        unstable {
            echo 'Pipeline имеет статус UNSTABLE.'
            echo 'Необходимо проверить результаты тестирования.'
        }
    }
}
