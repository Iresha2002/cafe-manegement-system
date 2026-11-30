pipeline {
    agent { label 'rootless-docker' }

    stages {
        stage('Checkout') {
            steps {
                echo 'Cloning latest code from GitHub...'
                checkout scm
            }
        }

        stage('Setup Environment') {
            steps {
                echo 'Ensuring backend environment configuration exists...'
                sh '''
                if [ ! -f backend/.env ]; then
                    echo "Creating backend/.env from .env.example..."
                    cp backend/.env.example backend/.env
                fi
                '''
            }
        }

        stage('Verify Tools') {
            steps {
                echo 'Checking Docker tools on rootless agent...'
                sh 'whoami'
                sh 'docker context show'
                sh 'docker --version'
                sh 'docker compose version'
            }
        }

        stage('Build Containers') {
            steps {
                echo 'Building Cafe Frontend and Backend Docker images...'
                sh 'docker compose build'
            }
        }

        stage('Deploy') {
            steps {
                echo 'Starting Cafe Management System containers (Database, Backend, Frontend)...'
                sh 'docker compose up -d'
            }
        }

        stage('Verify Running Services') {
            steps {
                echo 'Checking running cafe containers...'
                sh 'docker compose ps'
            }
        }
    }

    post {
        success {
            echo '🎉 Cafe Management System successfully built and deployed via Jenkins on PC 1!'
        }
        failure {
            echo '❌ Deployment failed. Please inspect the console output.'
        }
    }
}
