# Jenkins Pipeline – Resilience with `timeout` and `retry`

## 🚨 Scenarios Demonstrated

While learning this pipeline, I didn't have an actual application or integration test scripts. Instead, I simulated different behaviors using simple shell commands to understand how `retry` and `timeout` work in Jenkins.

---

### 1. Simulating a Failed Integration Test using `exit 1`

Instead of running:

```bash
./run-integration-tests.sh
```

I used:

```bash
exit 1
```

This command immediately returns a non-zero exit code, causing Jenkins to treat the step as failed.

Because the command was wrapped inside:

```groovy
retry(3) {
    sh 'exit 1'
}
```

Jenkins automatically retried the command three times before finally marking the stage as failed.

**Observed Output**

```text
Running...
script returned exit code 1

Retrying...

Running...
script returned exit code 1

Retrying...

Running...
script returned exit code 1

Finished: FAILURE
```

**Learning**

- `retry(3)` means Jenkins will attempt the enclosed block up to **three times**.
- If every attempt fails, the pipeline fails.
- This is useful for transient failures such as network glitches or temporarily unavailable services.

---

### 2. Simulating a Flaky Test that Eventually Succeeds

To mimic a flaky integration test, I used a counter inside a `script` block.

The first two attempts intentionally failed using:

```groovy
error("Temporary failure")
```

The third attempt succeeded.

**Observed Output**

```text
Attempt 1
Temporary failure

Retrying...

Attempt 2
Temporary failure

Retrying...

Attempt 3
Success!
```

**Learning**

- `retry` only retries when the enclosed step throws an error.
- Once an attempt succeeds, Jenkins immediately exits the retry block and continues with the next stage.
- This closely resembles real-world flaky integration tests.

---

### 3. Demonstrating `timeout`

Since I didn't have a deployment script, I simulated a long-running process using:

```bash
sleep 20
```

and wrapped it inside:

```groovy
timeout(time: 10, unit: 'SECONDS') {
    sh 'sleep 20'
}
```

**Observed Output**

```text
Sleeping...

Timeout has been exceeded

Finished: ABORTED
```

**Learning**

- `timeout` limits the maximum execution time of the enclosed block.
- If the limit is exceeded, Jenkins aborts the step.
- This prevents pipelines from hanging indefinitely.

---

### 4. Demonstrating a Successful Timeout Block

I changed the timeout to:

```groovy
timeout(time: 20, unit: 'SECONDS')
```

while the command only slept for:

```bash
sleep 5
```

The pipeline completed successfully.

**Learning**

- `timeout` only aborts execution when the specified duration is exceeded.
- If the block finishes within the limit, the pipeline continues normally.

---

### 5. Combining `retry` with `timeout`

Finally, I combined both concepts:

```groovy
timeout(time: 15, unit: 'SECONDS') {
    retry(3) {
        sh 'sleep 8 && exit 1'
    }
}
```

Each retry attempted to:

- Sleep for 8 seconds
- Exit with failure

The first attempt consumed about 8 seconds.

During the second retry, the total execution time exceeded the 15-second timeout, causing Jenkins to abort the pipeline before all retries could complete.

**Learning**

- The timeout applies to the **entire retry block**, not each retry individually.
- Even if retries remain, Jenkins stops execution once the timeout is reached.

---

# 📚 What This Pipeline Does

This Jenkins pipeline demonstrates two resilience features commonly used in production CI/CD pipelines:

- **`retry`** – Automatically retries failed steps to recover from temporary failures.
- **`timeout`** – Prevents jobs from running indefinitely by enforcing a maximum execution time.

Together, these features make pipelines more reliable and prevent unnecessary failures caused by transient infrastructure or network issues.

---

## Understanding `retry`

Example:

```groovy
retry(3) {
    sh './run-integration-tests.sh'
}
```

If the command fails:

- Jenkins retries automatically.
- A successful retry allows the pipeline to continue.
- If all retries fail, the stage fails.

Typical production use cases include:

- Flaky integration tests
- Temporary database outages
- Network connectivity issues
- Kubernetes pods still starting
- External APIs returning temporary errors

---

## Understanding `timeout`

Example:

```groovy
timeout(time: 5, unit: 'MINUTES') {
    sh './run-integration-tests.sh'
}
```

Jenkins allows the enclosed block to execute for at most five minutes.

If the limit is exceeded:

- The running process is terminated.
- The stage is aborted.
- The pipeline stops unless handled.

Typical production use cases include:

- Hung deployment scripts
- Waiting indefinitely for external services
- Long-running shell scripts
- Stuck test suites

---

## Combining `retry` and `timeout`

```groovy
timeout(time: 5, unit: 'MINUTES') {
    retry(3) {
        sh './run-integration-tests.sh'
    }
}
```

Execution flow:

```text
Start
   │
   ▼
Timeout (5 min)
   │
   ▼
Retry Attempt 1
   │
   ├── Success → Continue
   └── Failure
         │
Retry Attempt 2
         │
         ├── Success → Continue
         └── Failure
               │
Retry Attempt 3
               │
               ├── Success → Continue
               └── Failure → Pipeline Failed
```

If the total execution time exceeds the timeout at any point, Jenkins aborts the block even if retries remain.

---

# 💡 Key Learnings

- `retry()` automatically reruns failed steps without manual intervention.
- `retry()` is useful only for temporary or intermittent failures.
- `timeout()` prevents builds from hanging forever.
- The timeout timer starts before the first retry and continues across all retry attempts.
- A timeout can terminate the retry block before all retries are exhausted.
- Stage-level timeouts (`options { timeout(...) }`) apply to the entire stage.
- Step-level timeouts (`timeout { ... }`) apply only to the enclosed block.
- Combining `retry` and `timeout` makes Jenkins pipelines more resilient while preventing wasted build resources.
- These features are widely used in production CI/CD pipelines to improve reliability and reduce failures caused by temporary infrastructure issues.