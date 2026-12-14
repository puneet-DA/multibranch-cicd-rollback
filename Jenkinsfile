pipeline {
    agent any

    environment {
        DOCKER_IMAGE = "puneetb364/multibranch-cicd-rollback"
        STAGING_HOST = "ubuntu@54.173.77.30"
        PROD_HOST    = "ubuntu@54.80.72.132"
        NOTIFY_EMAIL = "puneetb364@gmail.com"
    }

    stages {
        stage('Checkout & Verify') {
            steps {
                echo "Building branch: ${env.BRANCH_NAME} | Build #${env.BUILD_NUMBER}"
                sh 'python3 -m py_compile app.py'
            }
        }

        stage('Build Docker Image') {
            when {
                anyOf {
                    branch 'staging'
                    branch 'main'
                }
            }
            steps {
                sh "docker build -t ${DOCKER_IMAGE}:${BUILD_NUMBER} ."
            }
        }

        stage('Push to Docker Hub') {
            when {
                anyOf {
                    branch 'staging'
                    branch 'main'
                }
            }
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-creds',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''
                        echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin
                        docker push ${DOCKER_IMAGE}:${BUILD_NUMBER}
                    '''
                }
            }
        }

        stage('Deploy to Staging') {
            when { branch 'staging' }
            steps {
                sshagent(credentials: ['ec2-deploy-ssh']) {
                    sh """
                        scp -o StrictHostKeyChecking=no deploy.sh healthcheck.sh ${STAGING_HOST}:~/app/
                        ssh -o StrictHostKeyChecking=no ${STAGING_HOST} "chmod +x ~/app/*.sh && ~/app/deploy.sh ${DOCKER_IMAGE} ${BUILD_NUMBER}"
                    """
                }
            }
        }

        stage('Deploy to Production') {
            when { branch 'main' }
            steps {
                sshagent(credentials: ['ec2-deploy-ssh']) {
                    sh """
                        scp -o StrictHostKeyChecking=no deploy.sh healthcheck.sh ${PROD_HOST}:~/app/
                        ssh -o StrictHostKeyChecking=no ${PROD_HOST} "chmod +x ~/app/*.sh && ~/app/deploy.sh ${DOCKER_IMAGE} ${BUILD_NUMBER}"
                    """
                }
            }
        }
    }

    post {
        success {
            mail to: "${NOTIFY_EMAIL}",
                 subject: "✅ SUCCESS: ${env.JOB_NAME} [${env.BRANCH_NAME}] Build #${env.BUILD_NUMBER}",
                 body: "Build #${env.BUILD_NUMBER} on branch '${env.BRANCH_NAME}' succeeded and passed health checks.\nLogs: ${env.BUILD_URL}"
        }
        failure {
            mail to: "${NOTIFY_EMAIL}",
                 subject: "❌ FAILED / ROLLED BACK: ${env.JOB_NAME} [${env.BRANCH_NAME}] Build #${env.BUILD_NUMBER}",
                 body: "Build #${env.BUILD_NUMBER} on branch '${env.BRANCH_NAME}' failed or triggered an automatic rollback.\nCheck console output: ${env.BUILD_URL}"
        }
    }
}
