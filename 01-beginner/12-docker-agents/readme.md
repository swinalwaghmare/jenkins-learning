# Jenkins Docker Agent Demo

## 🎯 Objective

Learn how to execute a Jenkins Pipeline inside a Docker container instead of directly on the Jenkins host.

This demo uses a Maven Docker image containing Maven 3.8.6 and OpenJDK 11.

---

## 📚 Concept

This project demonstrates the Jenkins Docker Agent:

```groovy
agent {
    docker {
        image 'maven:3.8.6-openjdk-11'
        args '-v /root/.m2:/root/.m2'
    }
}
```

Jenkins starts a Docker container using the specified Maven image and executes the pipeline steps inside that container.

This allows the pipeline to use a consistent Maven and Java environment without depending on the versions installed directly on the Jenkins host.

---

## 🏗️ Project Structure

```text
jenkins-docker-agent-demo/
│
├── Jenkinsfile
├── pom.xml
├── README.md
├── commands.md
└── notes.md
```

---

## 🔧 Implementation

### Jenkinsfile

```groovy
pipeline {
    agent {
        docker {
            image 'maven:3.8.6-openjdk-11'
            args '-v /root/.m2:/root/.m2'
        }
    }

    stages {
        stage('Build') {
            steps {
                sh 'echo "Running inside Docker container"'
                sh 'mvn --version'
                sh 'mvn clean package'
            }
        }
    }
}
```

### pom.xml

```xml
<?xml version="1.0" encoding="UTF-8"?>

<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0
         https://maven.apache.org/xsd/maven-4.0.0.xsd">

    <modelVersion>4.0.0</modelVersion>

    <groupId>com.example</groupId>
    <artifactId>docker-agent-demo</artifactId>
    <version>1.0-SNAPSHOT</version>

</project>
```

The `pom.xml` is intentionally minimal because this exercise is focused on the Jenkins Docker Agent rather than Maven application development.

---

## 🚀 How to Run

### 1. Verify Docker

```bash
docker --version
```

### 2. Verify Jenkins can access Docker

```bash
sudo -u jenkins docker ps
```

If required:

```bash
sudo usermod -aG docker jenkins
sudo systemctl restart jenkins
```

### 3. Create Jenkins Pipeline

Go to:

```text
Jenkins Dashboard
    ↓
New Item
    ↓
Pipeline
    ↓
Pipeline Definition
    ↓
Pipeline script
```

Paste the Jenkinsfile and save it.

### 4. Run

```text
Build Now
    ↓
Console Output
```

---

## 👀 Expected Output

The console output should show Maven running inside the Docker agent.

Important output includes:

```text
Running inside Docker container
```

and:

```text
Apache Maven 3.8.6
Java version: 11
```

The Maven build should finish with:

```text
[INFO] BUILD SUCCESS
```

and:

```text
Finished: SUCCESS
```

---

## 🧪 Failure Scenario

To intentionally make the pipeline fail, change:

```groovy
sh 'mvn clean package'
```

to:

```groovy
sh 'mvn this-command-does-not-exist'
```

Maven will fail and Jenkins will mark the pipeline as:

```text
Finished: FAILURE
```

This demonstrates that a command failure inside the Docker container causes the Jenkins stage and pipeline to fail.

---

## ✅ Success Scenario

Restore:

```groovy
sh 'mvn clean package'
```

The pipeline should execute successfully:

```text
Docker container starts
        ↓
Maven version displayed
        ↓
Maven build executes
        ↓
BUILD SUCCESS
        ↓
Jenkins pipeline SUCCESS
```

---

## 🚨 Errors Encountered

No errors were encountered during the initial implementation.

Potential environment-specific issues include Jenkins not having permission to access Docker or the Docker Pipeline plugin not being installed.

---

## 💡 Key Learnings

1. `agent docker` runs Jenkins pipeline steps inside a Docker container.
2. The Docker image defines the build environment.
3. `maven:3.8.6-openjdk-11` provides Maven and Java 11.
4. Jenkins needs access to the Docker daemon.
5. The `/root/.m2` volume can be used to persist Maven's dependency cache.
6. A Docker agent helps make CI environments more consistent and reproducible.

---

## 🔄 Real-World Use Cases

Docker agents are useful when different projects require different build environments.

For example:

```text
Java 11 project
      ↓
Maven + Java 11 Docker image

Java 17 project
      ↓
Maven + Java 17 Docker image

Node.js project
      ↓
Node.js Docker image
```

This avoids installing every tool and version directly on the Jenkins server.

---

## 🧠 Important Jenkins Syntax

```groovy
agent {
    docker {
        image 'maven:3.8.6-openjdk-11'
        args '-v /root/.m2:/root/.m2'
    }
}
```
