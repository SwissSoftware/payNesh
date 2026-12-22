# Tasks

## 1. Preparation and baseline on Java 21

- [x] 1.1 Check that the new base images exist for amd64 and arm64 (`docker pull --platform linux/amd64` and `linux/arm64` of `maven:3.10.0-eclipse-temurin-25-alpine` and `eclipse-temurin:25-jre-alpine`, design D2); verify that all four pulls succeed, or record the alternative tag in design D2 if one does not
- [x] 1.2 Measure the Java 21 baseline before changing anything (design D5): in `deploy/cloud` with `POS_BACKEND_MEMORY=512m` and two businesses, record container memory (`docker stats --no-stream`) of a backend after startup and after `selftest.sh`, and the heap in use from a temporary `-Xlog:gc:stdout`; verify that the numbers are written into "Measurement results" in design.md

## 2. Backend on Java 25

- [x] 2.1 Set `<java.version>25</java.version>` in `backend/pom.xml`; verify with JDK 25 that the CI lint command (`./mvnw -B -ntp clean test-compile -Dmaven.compiler.showWarnings=true -Dmaven.compiler.failOnWarning=true "-Dmaven.compiler.compilerArgument=-Xlint:all,-processing,-serial"`) passes, fixing any new warning in the code as in design D4
- [x] 2.2 Run `./mvnw -B -ntp verify` in `backend/` on JDK 25; verify that all tests pass and that the test log has no new JVM warnings; if the libwebp JNI warning appears, add `--enable-native-access=ALL-UNNAMED` to Surefire's `argLine` (design D4) and verify that it is gone
- [x] 2.3 Switch `backend/Dockerfile` to the Java 25 build and runtime images and add `-XX:+UseCompactObjectHeaders` (and `--enable-native-access=ALL-UNNAMED` if 2.2 needed it) to the `ENTRYPOINT` (design D2–D4); verify that `docker build` succeeds, that `java -XX:+PrintFlagsFinal -version` in the image shows `UseCompactObjectHeaders = true` with the ENTRYPOINT options, and that the container's startup log is free of warnings and `/health` answers

## 3. Portal on Java 25

- [x] 3.1 Set `<java.version>25</java.version>` in `portal/pom.xml`; verify that the CI lint command and `./mvnw -B -ntp verify` pass in `portal/` on JDK 25 without new warnings
- [x] 3.2 Switch `portal/Dockerfile` to the Java 25 images and add `-XX:+UseCompactObjectHeaders` to the `ENTRYPOINT`; verify that `docker build` succeeds and that the container starts within its `mem_limit` of 384m with a clean log and a healthy `/health`

## 4. CI and local development

- [x] 4.1 Set `java-version: '25'` for the `backend` and `portal` jobs in `.github/workflows/ci.yml`; verify that all CI jobs, including `cloud`, pass on the pull request
- [x] 4.2 Set `.java-version` to the installed JDK 25 (e.g. `25`, matching the name `jenv versions` shows) and change "Java 21" to "Java 25" in `README.md`; verify that `java -version` in the repository reports 25 with jenv and that `backend/run-local.sh` starts the backend

## 5. Memory measurement and sizing

- [x] 5.1 Repeat the measurement of 1.2 with the Java 25 images under the same conditions and record the numbers and the difference in design D5; verify that both columns are filled in
- [x] 5.2 Decide on `POS_BACKEND_MEMORY` by design D5: if the margin allows, lower the default in `deploy/cloud/tenant.sh` and `deploy/cloud/.env.example` and update the sizing note in `docs/cloud-operations.md`; otherwise only mention Java 25 and the measured gain there; verify that the documented default matches `tenant.sh` and that `selftest.sh` passes with that value

## 6. Integration check

- [x] 6.1 Run the full hosted setup locally (`deploy/cloud`, two businesses, registration on) on the new images: log in, create an order, print/preview a ticket, upload a WebP menu image, export an invoice PDF and the Excel sales report; verify that everything works and that the backend and portal logs show no warnings or errors
- [x] 6.2 Check that no Java 21 reference is left: `grep -rnE "temurin-21|21-jre|java-version: '21'|<java.version>21|Java 21"` over the repository outside `openspec/changes/` and build output; verify that it finds nothing

## Workflow follow-up

- Archive the change after review and a successful update of the hosted servers (`tenant.sh update-all`).
- Consider a follow-up change for the AOT cache if startup time becomes important (see proposal, Out of scope).
