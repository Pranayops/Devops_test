pipeline {
  agent any
  environment {
    AWS_ACCOUNT_ID = credentials('aws-account-id')
    AWS_REGION     = 'us-east-1'
    REGISTRY       = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
    IMAGE          = "${REGISTRY}/orders-service"
  }
  stages {
    stage('Checkout') {
      steps { checkout scm }
    }
    stage('Lint and Test') {
      steps {
        sh '''
          python3 -m venv .venv
          . .venv/bin/activate
          pip install -r app/requirements.txt -r app/requirements-dev.txt
          flake8 app
          python -m pytest app
        '''
      }
    }
    stage('Build') {
      steps { sh 'docker build -t $IMAGE:$GIT_COMMIT .' }
    }
    stage('Push to ECR') {
      steps {
        withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'AWS_CRED']]) {
          sh '''
            aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $REGISTRY
            docker push $IMAGE:$GIT_COMMIT
          '''
        }
      }
    }
  }
  post {
    success { echo 'Pipeline succeeded' }
    failure { echo 'Pipeline failed' }
    always  { deleteDir() }
  }
}