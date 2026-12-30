pipeline {
  agent any
  options {
    timeout(time: 20, unit: 'MINUTES')
    buildDiscarder(logRotator(numToKeepStr: '10'))
    disableConcurrentBuilds()
  }
  environment {
    AWS_ACCOUNT_ID = credentials('aws-account-id')
    AWS_REGION     = 'us-east-1'
    REGISTRY       = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
    IMAGE          = "${REGISTRY}/orders-service"
  }
  stages {
    // 1. Get the code
    stage('Checkout') {
      steps { checkout scm }
    }
    // 2. Check code style and run tests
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
    // 3. Build the image
    stage('Build') {
      steps { sh 'docker build -t $IMAGE:$GIT_COMMIT .' }
    }
    // 4. Stop if the image has critical security issues
    stage('Scan') {
      steps {
        sh 'docker run --rm -v /var/run/docker.sock:/var/run/docker.sock aquasec/trivy:0.69.3 image --severity CRITICAL --ignore-unfixed --exit-code 1 $IMAGE:$GIT_COMMIT'
      }
    }
    // 5. Upload the image to ECR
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
    // 6. Tell ECS to run the new image
    stage('Deploy to ECS') {
      steps {
        withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'AWS_CRED']]) {
          sh '''
cat > task.json <<EOF
[{"name": "orders", "image": "$IMAGE:$GIT_COMMIT", "memory": 256,
  "portMappings": [{"containerPort": 5000, "hostPort": 5000}],
  "healthCheck": {"command": ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')"]},
  "logConfiguration": {"logDriver": "awslogs", "options": {"awslogs-group": "/orders-service", "awslogs-region": "$AWS_REGION"}}}]
EOF
aws ecs register-task-definition --region $AWS_REGION --family orders --network-mode bridge --container-definitions file://task.json
aws ecs update-service --region $AWS_REGION --cluster orders --service orders --task-definition orders
aws ecs wait services-stable --region $AWS_REGION --cluster orders --services orders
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