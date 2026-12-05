pipeline {
    /*
     * Лабораторная работа № 4. Индивидуальное задание, вариант 3.
     *
     * Требование варианта:
     *   организовать отдельные этапы для модульных и интеграционных тестов,
     *   не допуская повторного выполнения одних и тех же тестов.
     *
     * Дополнительно учтены практические рекомендации из примера преподавателя:
     *   - явные пути JAVA_HOME и MAVEN_HOME в блоке environment;
     *   - этап Fix Git Ownership для локального репозитория;
     *   - chcp 65001 в консольных шагах;
     *   - триггер pollSCM для автоматического запуска по коммиту.
     */

    agent {
        label 'windows-java21-agent'
    }

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        disableConcurrentBuilds()
    }

    triggers {
        pollSCM('H/2 * * * *')
    }

    environment {
        JAVA_HOME  = 'C:\\Program Files\\Eclipse Adoptium\\jdk-25.0.5.8-hotspot'
        MAVEN_HOME = 'C:\\Users\\Ekaterina\\Desktop\\6\\.tools\\apache-maven-3.10.0'
        PATH       = "C:\\Users\\Ekaterina\\Desktop\\6\\.tools\\apache-maven-3.10.0\\bin;C:\\Program Files\\Eclipse Adoptium\\jdk-25.0.5.8-hotspot\\bin;${env.PATH}"
    }

    stages {
        stage('Fix Git Ownership') {
            steps {
                bat 'git config --global --add safe.directory C:/Users/Ekaterina/Desktop/6/task-manager-cicd'
                bat 'git config --global --add safe.directory C:/Users/Ekaterina/Desktop/6/repos/task-manager-cicd.git'
                bat "git config --global --add safe.directory \"${env.WORKSPACE}\""
            }
        }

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
                bat '''
                    @echo off
                    chcp 65001 >nul
                    mvn -B -ntp clean test -DskipITs=true
                '''
            }
        }

        stage('Integration Tests') {
            steps {
                echo 'Запуск только интеграционных тестов Failsafe'
                bat '''
                    @echo off
                    chcp 65001 >nul
                    mvn -B -ntp verify -DskipUTs=true -DskipITs=false
                '''
            }
        }

        stage('Package') {
            steps {
                echo 'Формирование исполняемого JAR без повторного запуска тестов'
                bat '''
                    @echo off
                    chcp 65001 >nul
                    mvn -B -ntp package -DskipUTs=true -DskipITs=true
                '''
            }
            post {
                success {
                    archiveArtifacts(
                        artifacts: 'target/task-manager-cicd-1.0.0.jar',
                        fingerprint: true
                    )
                }
            }
        }

        stage('Generate Reports') {
            steps {
                echo 'Формирование HTML-отчёта Surefire'
                bat '''
                    @echo off
                    chcp 65001 >nul
                    mvn -B -ntp surefire-report:report-only -DoutputName=surefire-report
                '''
                echo 'Формирование HTML-отчёта Failsafe'
                bat '''
                    @echo off
                    chcp 65001 >nul
                    mvn -B -ntp surefire-report:failsafe-report-only -DoutputName=failsafe-report
                '''
                echo 'Формирование HTML-отчёта JaCoCo'
                bat '''
                    @echo off
                    chcp 65001 >nul
                    mvn -B -ntp jacoco:report
                '''
            }
        }
    }

    post {
        always {
            /*
             * Публикация XML-отчётов обоих видов тестов.
             * allowEmptyResults не отменяет требование анализировать
             * фактическое наличие отчётов.
             */
            junit(
                allowEmptyResults: true,
                testResults: 'target/surefire-reports/TEST-*.xml,target/failsafe-reports/TEST-*.xml'
            )

            archiveArtifacts(
                artifacts: 'target/surefire-reports/**,target/failsafe-reports/**,target/site/**,target/jacoco.exec',
                allowEmptyArchive: true
            )

            /*
             * Если установлен HTML Publisher, отчёт JaCoCo открывается
             * прямо в интерфейсе Jenkins. Если плагина нет, сборка
             * не должна падать: HTML-отчёт остаётся в артефактах.
             */
            script {
                try {
                    publishHTML([
                        reportDir: 'target/site/jacoco',
                        reportFiles: 'index.html',
                        reportName: 'JaCoCo Coverage',
                        keepAll: true,
                        alwaysLinkToLastBuild: true,
                        allowMissing: true
                    ])
                } catch (Throwable ignored) {
                    echo 'HTML Publisher не установлен: отчёт JaCoCo сохранён в артефактах сборки.'
                }
            }
        }

        success {
            echo 'Pipeline выполнен успешно.'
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
