pipeline {
    agent { label 'rootless-docker' }

    stages {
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

        stage('Deploy to Azure Cloud via Ansible') {
            steps {
                echo 'Deploying pre-built Docker Hub images to Azure VM via Ansible...'
                withCredentials([sshUserPrivateKey(credentialsId: 'azure-ssh-key', keyFileVariable: 'SSH_KEY')]) {
                    dir('cafe-manegement-system/ansible') {
                        sh 'ansible-playbook -i inventory.ini playbook.yml -e "ansible_ssh_private_key_file=$SSH_KEY"'
                    }
                }
            }
        }
    }

    post {
        success {
            echo '🎉 Cafe Management System built, pushed to Docker Hub, and deployed to Azure Cloud!'
        }
        failure {
            echo '❌ Pipeline failed. Please inspect Console Output.'
        }
    }
}
