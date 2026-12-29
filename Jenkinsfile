pipeline {
  agent any
  environment {
    AWS_REGION = 'us-east-1'
    REGISTRY   = '342477303992.dkr.ecr.us-east-1.amazonaws.com'
    IMAGE      = '342477303992.dkr.ecr.us-east-1.amazonaws.com/orders-service'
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
        withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-ecr']]) {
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