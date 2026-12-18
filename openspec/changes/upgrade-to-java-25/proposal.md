# Proposal

## Why

Java 25 is the current LTS release and Spring Boot 4.1, which `backend/` and `portal/` already use, supports it. Two of
its features matter for the hosted setup, where every business runs its own backend process: Compact Object Headers
(JEP 519) usually shrink the heap by 10–20 %, and the AOT cache (JEP 483/514/515) shortens startup. Java 21 stays
supported for years, so this is an opportunity rather than an emergency, and it is cheap while the build is small.

The memory each business needs depends mostly on the hosting model (one JVM per business with a base footprint of
about 200–300 MB), not on the Java version. Java 25 trims that footprint a bit but does not change it fundamentally;
only GraalVM Native Image would (~60–100 MB), at the cost of a slower and more fragile build and reflection
configuration. This change therefore aims at a clean, low-risk upgrade and measures the gain instead of promising it.

## What Changes

- `backend/` and `portal/` compile for and run on Java 25: `java.version` in both `pom.xml`, the Maven build images and
  the JRE runtime images in both `Dockerfile`s, both CI jobs, `.java-version` and the README.
- Both runtime images start the JVM with Compact Object Headers (`-XX:+UseCompactObjectHeaders`). The flag is still
  off by default in JDK 25.
- Any new compiler lint warning from JDK 25 is fixed in code, because CI treats warnings as errors. New runtime warnings
  (for example about restricted native access by the bundled libwebp) are handled explicitly rather than left in the
  log.
- Heap and container memory of a backend are measured on Java 21 and on Java 25, and the result is recorded in the
  design. `POS_BACKEND_MEMORY` (default 512 MB) and the sizing note in `docs/cloud-operations.md` change only if the
  measurement supports it.

Out of scope:

- GraalVM Native Image.
- The AOT cache. Its training run starts the application context, which runs Flyway against a database, so building it
  inside the image build needs more work. It is a candidate follow-up change once startup time matters (e.g. for
  suspend/resume).
- Changing the hosting model (several businesses per JVM).
- The Android build of `app/` (it brings its own JDK through Gradle/Android Studio) and other dependency upgrades.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The upgrade changes the runtime and the build, not the behaviour of any capability; the change sets
`skip_specs: true`.

## Impact

- Build: `backend/pom.xml`, `portal/pom.xml`, `backend/Dockerfile`, `portal/Dockerfile`, `.github/workflows/ci.yml`,
  `.java-version`.
- Docs: `README.md`, possibly `docs/cloud-operations.md` and `deploy/cloud/.env.example` (memory sizing).
- Possibly small code changes in `backend/src` and `portal/src` if JDK 25 lint or runtime warnings require them.
- Operations: hosted servers get the new images with the next `tenant.sh update-all`; the databases are not touched.
  Developers need a JDK 25 locally (jenv/Homebrew).
- Rollback: revert the change and rebuild the images; no data migration is involved.
