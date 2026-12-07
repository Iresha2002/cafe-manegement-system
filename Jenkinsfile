pipeline {
    agent { label 'rootless-docker' }

    stages {
        // ==================== CI STAGES ====================
        stage('Checkout') {
            steps {
                echo 'Cloning Cafe Management System from GitHub...'
                sh '''
                rm -rf cafe-manegement-system
                git clone https://github.com/Iresha2002/cafe-manegement-system.git
                '''
            }
        }

        stage('Build Docker Images') {
            steps {
                echo 'Setting up .env and building Docker images...'
                dir('cafe-manegement-system') {
                    sh '''
                    cp -n backend/.env.example backend/.env || true
                    docker compose build
                    '''
                }
            }
        }

        stage('Push to Docker Hub') {
            steps {
                echo 'Pushing images to Docker Hub (iresha2002)...'
                withCredentials([usernamePassword(credentialsId: 'dockerhub-creds', usernameVariable: 'DOCKER_USER', passwordVariable: 'DOCKER_PASS')]) {
                    dir('cafe-manegement-system') {
                        sh '''
                        echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin
                        docker compose push
                        docker logout
                        '''
                    }
                }
            }
        }

        // ==================== CD STAGES ====================
        stage('Pre-Deploy Server Check') {
            steps {
                echo 'Verifying Azure VM (104.208.81.14) is reachable over SSH...'
                withCredentials([sshUserPrivateKey(credentialsId: 'azure-ssh-key', keyFileVariable: 'SSH_KEY')]) {
                    dir('cafe-manegement-system/ansible') {
                        sh 'ansible cafe_cloud -i inventory.ini -m ping -e "ansible_ssh_private_key_file=$SSH_KEY"'
                    }
                }
            }
        }

        stage('Deploy to Azure (Ansible)') {
            steps {
                echo 'Deploying pre-built Docker Hub images to Azure VM via Ansible...'
                withCredentials([sshUserPrivateKey(credentialsId: 'azure-ssh-key', keyFileVariable: 'SSH_KEY')]) {
                    dir('cafe-manegement-system/ansible') {
                        sh 'ansible-playbook -i inventory.ini playbook.yml -e "ansible_ssh_private_key_file=$SSH_KEY"'
                    }
                }
            }
        }

        stage('Live Health Check') {
            steps {
                echo 'Verifying live Backend API and Frontend UI on Azure...'
                sh '''
                sleep 5
                curl -f http://104.208.81.14:5000
                echo ""
                curl -f -I http://104.208.81.14:5173
                '''
            }
        }
    }

    post {
        success {
            echo '🎉 CI/CD Complete! Built, pushed to Docker Hub, deployed to Azure, and verified live!'
        }
        failure {
            echo '❌ Pipeline failed. Please inspect Console Output.'
        }
    }
}
