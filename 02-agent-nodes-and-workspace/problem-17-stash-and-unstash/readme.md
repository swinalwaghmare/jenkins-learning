I'll set this up as Problem 4, using a single Linux agent to carry all three labels so it stays cheap.

**Problem 4 (Jenkins): share files between stages and nodes.** It builds on Problem 2: build a JAR once, then test and deploy that same file.

## Why it works

`stash` copies selected files from the workspace to the **controller**. `unstash` copies them into the current node's workspace, keeping paths such as `target/app.jar`. By default, stashes are discarded when the build finishes.

Your snippet assumes four things:

- Maven names the file `app.jar` (by default it's `<artifactId>-<version>.jar`).
- The JAR is runnable and understands `--test`.
- The test node has a compatible Java.
- `/opt/deployments` exists and is writable.

## Step 1: Prepare the agent

Reuse the Linux agent from Problem 2 (or recreate it), and change its labels to:

```
build-node test-node deploy-node
```

Don't create `/opt/deployments` yet.

## Step 2: Run this pipeline

Create a Pipeline job `stash-lab`. The `Build` stage generates a small Java app, so you don't need a Git repo.

```groovy
pipeline {
    agent none
    stages {
        stage('Build') {
            agent { label 'build-node' }
            steps {
                deleteDir()
                writeFile file: 'pom.xml', text: '''<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>lab</groupId>
  <artifactId>demo</artifactId>
  <version>1.0</version>
  <properties>
    <maven.compiler.source>17</maven.compiler.source>
    <maven.compiler.target>17</maven.compiler.target>
  </properties>
  <build>
    <finalName>app</finalName>
    <plugins>
      <plugin>
        <artifactId>maven-compiler-plugin</artifactId>
        <version>3.13.0</version>
      </plugin>
      <plugin>
        <artifactId>maven-jar-plugin</artifactId>
        <version>3.4.1</version>
        <configuration><archive><manifest><mainClass>App</mainClass></manifest></archive></configuration>
      </plugin>
    </plugins>
  </build>
</project>'''
                writeFile file: 'src/main/java/App.java', text: '''public class App {
    public static void main(String[] args) {
        boolean test = args.length > 0 && args[0].equals("--test");
        System.out.println(test ? "Self-test passed" : "App running");
    }
}
'''
                sh 'mvn clean package -DskipTests'
                stash includes: 'target/*.jar', name: 'app-jar'
            }
        }
        stage('Test') {
            agent { label 'test-node' }
            steps {
                deleteDir()
                unstash 'app-jar'
                sh 'java -jar target/app.jar --test'
            }
        }
        stage('Deploy') {
            agent { label 'deploy-node' }
            steps {
                deleteDir()
                unstash 'app-jar'
                sh 'cp target/app.jar /opt/deployments/'
            }
        }
    }
}
```

`deleteDir()` matters here: with all labels on one machine, leftover files could hide a missing `unstash`.

The first run should pass `Build` and `Test`, then **fail at `Deploy`** because the folder doesn't exist.

## Step 3: Fix it

On the **agent**, not the controller:

```bash
sudo mkdir -p /opt/deployments
sudo chown ubuntu:ubuntu /opt/deployments
```

Run again. It should succeed.

## Experiments

| Experiment | Expected result |
|---|---|
| Remove `<finalName>app</finalName>` | `Test` fails: can't access `target/app.jar` |
| Remove `unstash` from `Test` | Same error, for a different reason |
| Change the `unstash` name to `app` | No such saved stash |
| Compare `sha256sum target/app.jar` in `Test` and `Deploy` | Hashes match |

## Gotchas

- `stash` suits small files. For large or long-lived ones, use an artifact repository or S3.
- `archiveArtifacts` keeps files with the build record; `stash` is for passing them within a run.
- Copying a JAR isn't a full deployment: nothing restarts the app or handles rollback.

**Cleanup:** `rm /opt/deployments/app.jar`, then stop or terminate the agent.

**Interview answer:** "I build once, stash the JAR, and unstash it on the test and deploy nodes, so every stage uses the same artifact. For bigger or release artifacts, I'd use a repository."

Save your notes in `problem-04-stash/NOTES.md`, then paste the failed `Deploy` log and the successful run.


Let's understand **Problem 4: Sharing files between Jenkins stages and nodes using&#x20;**`stash`**&#x20;and&#x20;**`unstash` in very simple language.

The main goal is:

**Build a JAR file once, then use that exact same JAR file in the Test and Deploy stages.**

## **1. First, understand the problem**

Imagine you have a Jenkins pipeline with three stages:

Stage 1

**BUILD**

build-node

Creates `target/app.jar`

stash('app-jar')

Stage 2

**TEST**

test-node

Downloads the same JAR using `unstash`

Runs the test

unstash('app-jar')

Stage 3

**DEPLOY**

deploy-node

Gets the same JAR and copies it to `/opt/deployments/`

Why do we need this?

Because different Jenkins agents have different workspaces.

For example:

- Build agent creates the JAR in its workspace.
- Test agent has its own workspace.
- Deploy agent also has its own workspace.

The Test and Deploy agents cannot automatically see the files created by the Build agent.

That's why we use `stash` and `unstash`.

## **2. What are stash and unstash?**

Think of `stash` as putting a file into a temporary storage box.

Think of `unstash` as taking that file out of the box.

| Command            | Simple meaning                                   |
| ------------------ | ------------------------------------------------ |
| `stash`            | Save files temporarily                           |
| `unstash`          | Retrieve previously saved files                  |
| `deleteDir()`      | Clean the current workspace                      |
| `archiveArtifacts` | Keep build files as downloadable build artifacts |

For example:

```groovy
// Save the JAR
stash includes: 'target/*.jar', name: 'app-jar'

// Retrieve the JAR
unstash 'app-jar'
```

Here:

- `includes` tells Jenkins which files to save.
- `name` gives the saved files a name.
- `unstash` uses that name to retrieve them.

**Important:** Jenkins temporarily stores stashed files on the controller and can restore them into another agent's workspace.

## **3. Why are we using one Linux agent with three labels?**

Normally, we could create three different Jenkins agents.

But that requires more resources.

Instead, we are using one Linux agent and giving it three labels:

```plaintext
build-node test-node deploy-node
```

Think of labels as names or tags assigned to an agent.

When Jenkins sees:

```groovy
agent { label 'build-node' }
```

It searches for an agent with the `build-node` label.

The same machine can satisfy all three labels.

This keeps our lab simple and cheap.

## **4. Understanding the pipeline stage by stage**

### **Stage 1: Build**

```groovy
stage('Build') {
    agent { label 'build-node' }

    steps {
        deleteDir()

        // Create Java project
        // Create pom.xml
        // Create App.java

        sh 'mvn clean package -DskipTests'

        stash includes: 'target/*.jar', name: 'app-jar'
    }
}
```

What happens here?

1. Jenkins selects the Linux agent.
2. `deleteDir()` cleans the workspace.
3. Jenkins creates a simple Java application.
4. Maven compiles the Java code and creates a JAR file.
5. `stash` saves the JAR temporarily.

Our JAR file is:

```plaintext
target/app.jar
```

### **Stage 2: Test**

```groovy
stage('Test') {
    agent { label 'test-node' }

    steps {
        deleteDir()

        unstash 'app-jar'

        sh 'java -jar target/app.jar --test'
    }
}
```

What happens here?

1. Jenkins selects an agent with the `test-node` label.
2. Cleans its workspace.
3. `unstash` retrieves the JAR created in Build.
4. Java executes the JAR with `--test`.

The Java application prints:

```plaintext
Self-test passed
```

This confirms that the application ran successfully.

### **Stage 3: Deploy**

```groovy
stage('Deploy') {
    agent { label 'deploy-node' }

    steps {
        deleteDir()

        unstash 'app-jar'

        sh 'cp target/app.jar /opt/deployments/'
    }
}
```

What happens here?

1. Jenkins selects an agent with the `deploy-node` label.
2. Cleans its workspace.
3. Retrieves the same JAR using `unstash`.
4. Copies the JAR into `/opt/deployments/`.

That's it!

## **5. Why will the first pipeline run fail?**

This is intentional.

Your deployment command is:

```bash
cp target/app.jar /opt/deployments/
```

But the `/opt/deployments/` directory doesn't exist yet.

Therefore, the Build and Test stages should succeed, but Deploy should fail.

You might see an error similar to:

```plaintext
cp: cannot create regular file
'/opt/deployments/': No such file or directory
```

This is part of the experiment.

### **Fix the problem**

Connect to your Linux agent and execute:

```bash
sudo mkdir -p /opt/deployments
```

This creates the directory.

Then:

```bash
sudo chown ubuntu:ubuntu /opt/deployments
```

This gives the `ubuntu` user ownership of the directory.

Now run your Jenkins pipeline again.



Expected result

&#x20;All three stages should succeed.



*Note: Replace `ubuntu` with the actual Linux username running your Jenkins agent if different.*

## **6. Understanding the experiments**

These experiments help you understand why `stash` and `unstash` are important.

| Experiment                          | What you learn                             |
| ----------------------------------- | ------------------------------------------ |
| Remove `<finalName>app</finalName>` | Maven may create a differently named JAR   |
| Remove `unstash` from Test          | Test agent won't receive the JAR           |
| Change stash name to `app`          | Jenkins cannot find a stash with that name |
| Compare SHA256 hashes               | Both stages received identical files       |

For the hash experiment, execute:

```bash
sha256sum target/app.jar
```

Run it in both Test and Deploy.

If the hashes match, both stages have exactly the same file.

## **7. Important concepts to remember**

`stash`**&#x20;vs&#x20;**`archiveArtifacts`

They look similar, but their purposes are different.

- `stash`: Temporarily transfers files between stages during the same pipeline run.
- `archiveArtifacts`: Keeps files attached to the Jenkins build so they can be accessed later.

Also, `stash` is best for relatively small files. For large production artifacts, artifact repositories such as Nexus or Artifactory are more suitable.

## **8. What are you actually learning from Problem 4?**

By completing this practical, you are learning:

1. How Jenkins agents have separate workspaces.
2. How to transfer files between agents.
3. How to use `stash` and `unstash`.
4. How to build an artifact only once.
5. How to test and deploy the same artifact.
6. How to troubleshoot a deployment failure.

**Interview question: Why do we use stash and unstash in Jenkins?**

A good answer:

"Jenkins agents have separate workspaces, so files created on one agent aren't automatically available on another. We use `stash` to temporarily save files and `unstash` to retrieve them on another agent. This allows us to build an artifact once and reuse the same artifact across testing and deployment stages."

**My suggestion:** Don't just copy the pipeline and run it. First understand the Build stage, then Test, then Deploy. The experiments are particularly important because they show you what happens when file sharing is missing or incorrectly configured.