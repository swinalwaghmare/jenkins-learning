# Jenkins Conditional Stage Execution Demo

## 🎯 Objective

The objective of this exercise is to understand how Jenkins controls stage execution using the Declarative Pipeline `when` condition.

The pipeline demonstrates:

* Branch-based stage execution
* Multiple conditions using `allOf`
* Environment variable conditions
* Custom conditions using `expression`
* Skipped stages in Jenkins Console Output

---

## 📚 Concept

Jenkins `when` allows a pipeline to decide whether a stage should execute.

For example:

```groovy
stage('Deploy Staging') {
    when {
        branch 'develop'
    }

    steps {
        echo 'Deploying to Staging...'
    }
}
```

This stage runs only when the current branch is `develop`.

The pipeline also demonstrates `allOf`:

```groovy
when {
    allOf {
        branch 'main'
        environment name: 'AUTO_DEPLOY', value: 'true'
    }
}
```

Both conditions must be true for the stage to execute.

---

## 🏗️ Project Structure

```text
jenkins-when-demo/
│
├── Jenkinsfile
├── README.md
├── commands.md
└── notes.md
```

---

## 🔧 Implementation

The pipeline contains four stages:

```text
Build
  ↓
Deploy Staging
  ↓
Deploy Production
  ↓
Feature Branch
```

### Build

The Build stage always executes.

```groovy
stage('Build') {
    steps {
        echo "Building project..."
    }
}
```

### Deploy Staging

Runs only on the `develop` branch.

```groovy
when {
    branch 'develop'
}
```

### Deploy Production

Runs only when:

```text
Branch = main
AND
AUTO_DEPLOY = true
```

```groovy
when {
    allOf {
        branch 'main'
        environment name: 'AUTO_DEPLOY', value: 'true'
    }
}
```

### Feature Branch

Runs when the branch starts with:

```text
feature/
```

The Multibranch Pipeline implementation uses:

```groovy
when {
    expression {
        env.BRANCH_NAME.startsWith('feature/')
    }
}
```

---

## 🚀 How to Run

Create the repository:

```bash
mkdir jenkins-when-demo
cd jenkins-when-demo
```

Create the Jenkinsfile:

```bash
touch Jenkinsfile
```

Initialize Git:

```bash
git init
git add Jenkinsfile
git commit -m "Add Jenkins conditional stage demo"
```

Create and push the required branches:

```bash
git checkout -b develop
git push -u origin develop
```

```bash
git checkout -b feature/login
git push -u origin feature/login
```

Create a Jenkins **Multibranch Pipeline** and connect it to the GitHub repository.

Jenkins will discover the branches and create jobs for them.

---

## 👀 Expected Output

### `develop`

Expected:

```text
Build → RUN
Deploy Staging → RUN
Deploy Production → SKIPPED
Feature Branch → SKIPPED
```

### `feature/login`

Expected:

```text
Build → RUN
Deploy Staging → SKIPPED
Deploy Production → SKIPPED
Feature Branch → RUN
```

### `main` + `AUTO_DEPLOY=true`

Expected:

```text
Build → RUN
Deploy Staging → SKIPPED
Deploy Production → RUN
Feature Branch → SKIPPED
```

### `main` + `AUTO_DEPLOY=false`

Expected:

```text
Build → RUN
Deploy Staging → SKIPPED
Deploy Production → SKIPPED
Feature Branch → SKIPPED
```

---

## 🧪 Failure Scenario

This exercise primarily demonstrates conditional execution rather than command failures.

A condition that evaluates to `false` does not cause the pipeline to fail.

Instead, Jenkins skips the stage.

For example:

```text
Branch = main
AUTO_DEPLOY = false
```

results in:

```text
Deploy Production → SKIPPED
```

The pipeline can still finish successfully.

---

## ✅ Success Scenario

For the production stage:

```text
Branch = main
AUTO_DEPLOY = true
```

Both conditions are satisfied:

```text
branch 'main' → TRUE

AUTO_DEPLOY=true → TRUE

allOf → TRUE

Deploy Production → RUN
```

---

## 🚨 Errors Encountered

No errors were encountered during the initial implementation.

One important configuration requirement is that branch-based conditions should be tested using a Jenkins Multibranch Pipeline or another branch-aware job configuration.

---

## 💡 Key Learnings

1. `when` controls whether a stage executes.
2. `branch` matches a specific branch.
3. `allOf` requires all conditions to be true.
4. `expression` allows custom Groovy conditions.
5. A stage skipped by `when` is not considered a pipeline failure.
6. Multibranch Pipeline is useful for branch-based CI/CD workflows.
7. `BRANCH_NAME` is useful for identifying the current branch in a Multibranch Pipeline.

---

## 🔄 Real-World Use Cases

A common CI/CD design is:

```text
feature/*
    ↓
Build + Test

develop
    ↓
Build + Test
    ↓
Deploy Staging

main
    ↓
Build + Test
    ↓
Deploy Production
```

An additional safety condition can prevent automatic production deployment:

```text
main
+
AUTO_DEPLOY=true
    ↓
Production Deployment
```

This reduces the chance of accidentally deploying code to production.

---

## 🧹 Cleanup

Delete the local project if it is no longer required:

```bash
rm -rf jenkins-when-demo
```

The Jenkins Multibranch Pipeline job can also be deleted from the Jenkins dashboard after testing.

---

## 📌 Important Syntax

```groovy
when {
    branch 'develop'
}
```

```groovy
when {
    allOf {
        branch 'main'
        environment name: 'AUTO_DEPLOY', value: 'true'
    }
}
```

```groovy
when {
    expression {
        env.BRANCH_NAME.startsWith('feature/')
    }
}
```
