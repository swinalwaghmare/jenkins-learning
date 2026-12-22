I'll turn this into Problem 3, with a small Dockerfile so the image build works on your EC2 Jenkins.

**Problem 3 (Jenkins): file I/O in a pipeline.** It tests how values pass between files, variables and stages.

## Why it works

| Where a value lives | Lasts for | Visible to |
|---|---|---|
| Groovy `def version` | Its `script` block | That block only |
| `env.APP_VERSION` | The rest of the build | All later stages |
| `version.txt` in the workspace | Until overwritten or cleaned | That node and workspace only |

`writeFile` and `readFile` use paths relative to the **workspace** on the current agent.

Your snippet's catch: `docker build ... .` needs a **Dockerfile** in the workspace, and nothing creates one.

## Step 1: Reproduce

Create a Pipeline job `file-io-lab`, paste your original script and run it. The version should print, then `docker build` should fail because there's no Dockerfile.

If you get `docker.sock` permission denied instead, repeat the Docker setup from Problem 1. `agent any` may also pick a leftover Windows or Linux agent, so disconnect those first.

## Step 2: Fix it

```groovy
pipeline {
    agent any
    stages {
        stage('Version Management') {
            steps {
                writeFile file: 'version.txt', text: "1.0.${BUILD_NUMBER}"
                writeFile file: 'Dockerfile', text: '''FROM alpine:3.20
COPY version.txt /version.txt
CMD ["cat", "/version.txt"]
'''
                script {
                    def version = readFile('version.txt').trim()
                    echo "App version: ${version}"
                    env.APP_VERSION = version
                }
            }
        }
        stage('Use Version') {
            steps {
                echo "Building version: ${env.APP_VERSION}"
                sh 'docker build -t myapp:${APP_VERSION} .'
                sh 'docker run --rm myapp:${APP_VERSION}'
                archiveArtifacts artifacts: 'version.txt'
            }
        }
    }
}
```

- `.trim()` removes surrounding spaces and newlines.
- `env.APP_VERSION` carries the value into the next stage.
- **Single quotes** in `sh` let the shell expand `${APP_VERSION}`. Double quotes make Groovy substitute it first, which is risky with untrusted input or secrets.
- `archiveArtifacts` saves the file with the build record.

## Experiments

| Experiment | Expected result |
|---|---|
| Run twice | Tags and output go up by one |
| Change `echo "Building..."` to single quotes | Prints `${env.APP_VERSION}` literally |
| Replace the first `writeFile` with `sh 'echo 1.0.$BUILD_NUMBER > version.txt'` | Still works |
| Then also remove `.trim()` | `docker build` breaks because of the newline |
| Add `echo "${version}"` in `Use Version` | Fails: `version` isn't defined there |

## Gotchas

- A file doesn't follow you to another node; use `stash`, as in Problem 2.
- Environment variables are strings, so `"false"` still counts as true in Groovy.
- `BUILD_NUMBER` restarts if you delete and recreate the job, so tags can repeat.

**Cleanup:** run `docker images myapp` on EC2, then `sudo docker rmi myapp:<tag>` for each one (add `sudo` to the first command if needed).

**Interview answer:** "I use `writeFile` and `readFile` for workspace files and `env` to pass small values between stages. Files are local to a node, so I use `stash` or artifacts to move or keep them."

Save your notes in `problem-03-file-io/NOTES.md`, then paste the console logs from the failed and fixed runs.