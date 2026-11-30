// =====================================================================
//  DevSecOps pipeline
//
//   1. Checkout            get the code
//   2. Secret Scan         Gitleaks  -> passwords / keys in the code?
//   3. SAST                Bandit + Semgrep -> dangerous code (SQL injection...)
//   4. Security Gate       stop here if 2 or 3 found problems
//   5. Build Images        docker build (frontend, backend, db, firewall)
//   6. Image Scan          Trivy -> known vulnerabilities (CVEs) in the images
//   7. Deploy              docker compose: only HTTPS 443 exposed, behind the WAF
//   8. DAST                OWASP ZAP attacks the running app through the firewall
// =====================================================================
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        // Secret from Jenkins Credentials: never in git, masked as **** in logs
        DB_PASSWORD = credentials('db-password')
        COMPOSE_PROJECT_NAME = 'devsecops'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'rm -rf reports && mkdir -p reports && chmod 777 reports'
                sh 'git log --oneline -3'
            }
        }

        stage('Secret Scan (Gitleaks)') {
            steps {
                // catchError: mark the stage red but keep going, so SAST also runs
                catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
                    sh '''
                        gitleaks detect --no-git --source . --config .gitleaks.toml \
                          --redact --verbose \
                          --report-format json --report-path reports/gitleaks.json
                    '''
                }
            }
        }

        stage('SAST (Bandit + Semgrep)') {
            steps {
                catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
                    // Both tools always run; the stage fails if either one finds something
                    sh '''
                        rc=0
                        echo "===== Bandit (Python security linter) ====="
                        bandit -r backend -f html -o reports/bandit.html --exit-zero
                        bandit -r backend -ll || rc=1

                        echo "===== Semgrep (custom security rules) ====="
                        semgrep scan --config .semgrep/ --error --metrics=off --disable-version-check backend || rc=1

                        exit $rc
                    '''
                }
            }
        }

        stage('Security Gate') {
            steps {
                script {
                    if (currentBuild.currentResult == 'FAILURE') {
                        error('SECURITY GATE: secrets or vulnerable code found. Fix the code before it can be built and deployed.')
                    }
                    echo 'Security gate passed: no secrets, no SAST findings.'
                }
            }
        }

        stage('Build Images') {
            steps {
                sh 'docker compose build'
            }
        }

        stage('Image Scan (Trivy)') {
            steps {
                // Fail on CRITICAL vulnerabilities that already have a fix available
                sh '''
                    for img in frontend backend db firewall; do
                      echo "===== Trivy: devsecops/$img ====="
                      trivy image --scanners vuln --severity CRITICAL --ignore-unfixed \
                        --exit-code 1 --no-progress "devsecops/$img:latest"
                    done
                '''
            }
        }

        stage('Deploy (behind firewall)') {
            steps {
                sh 'docker compose up -d --remove-orphans --wait --wait-timeout 180'
                sh 'docker compose ps'
            }
        }

        stage('DAST (OWASP ZAP)') {
            steps {
                // ZAP joins the app network and scans https://firewall:8443 (same path as a real user).
                // It writes its HTML report into the Jenkins volume, inside this build's workspace.
                sh '''
                    REL_WS="${WORKSPACE#/var/jenkins_home/}"
                    docker run --rm --network devsecops_edge \
                      -v jenkins_home:/zap/wrk:rw \
                      ghcr.io/zaproxy/zaproxy:stable \
                      zap-baseline.py -t https://firewall:8443 -I \
                        -r "$REL_WS/reports/zap-report.html"
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true
            publishHTML(target: [reportName: 'Bandit SAST Report', reportDir: 'reports', reportFiles: 'bandit.html',
                                 allowMissing: true, keepAll: true, alwaysLinkToLastBuild: true])
            publishHTML(target: [reportName: 'ZAP DAST Report', reportDir: 'reports', reportFiles: 'zap-report.html',
                                 allowMissing: true, keepAll: true, alwaysLinkToLastBuild: true])
        }
        success {
            echo 'App deployed securely: https://localhost'
        }
    }
}
