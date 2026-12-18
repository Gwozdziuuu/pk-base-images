# Keycloak for BlackBox: Docker Hardened Image, optimized build, started WITHOUT a shell.
#
# Keycloak is a Java application (Temurin JRE, TLS in Java - not OpenSSL). Its start script kc.sh only
# assembles a java command line; the image starts that java command directly (ENTRYPOINT below, the same
# options kc.sh 26.8.2 uses), so the shell and the userland kc.sh needed can go as well. What remains:
#   libc6, libgcc-s1 (+ gcc-14-base metadata) - glibc and its unwinder for the JVM
#   eclipse-temurin-21-jre, keycloak-26, ca-certificates, tzdata, base-files
# Removed (with their files and from all three dpkg registries):
#   bash, libtinfo6, sed, libacl1, libselinux1, libpcre2-8-0, coreutils, findutils, debianutils, debconf,
#   libgmp10, libcap2 - the shell userland of kc.sh
#   openssl, openssl-provider-legacy, libssl3t64, zlib1g, libzstd1 - not used by Java
#   libsystemd0, libasound2t64, libasound2-data, libstdc++6, libattr1 - not used by Keycloak
# The rootfs of the runtime image is slimmed inside the -dev stage (full tools available) and checked there:
# java has to start in the slimmed rootfs (chroot) - otherwise the build fails. The application test suite
# (app/run-tests.sh) then runs against this image. On a new Keycloak version compare ENTRYPOINT with
# the java command of kc.sh (docker run ... ; /proc/<java pid>/cmdline).
#
# Extra JVM options: JDK_JAVA_OPTIONS (read by the java launcher; JAVA_OPTS of kc.sh no longer applies).
# No shell in the container: administration via the Admin REST API / Ansible, not kcadm.sh.
ARG KEYCLOAK_DEV_IMAGE=dhi.io/keycloak:26-dev
ARG KEYCLOAK_IMAGE=dhi.io/keycloak:26
ARG JDK_IMAGE=quay.io/mrn_gwzodz/pk-ubi10-openjdk-25:1.24
ARG REMOVE_PACKAGES="bash libtinfo6 sed libacl1 libselinux1 libpcre2-8-0 coreutils findutils debianutils debconf libgmp10 libcap2 openssl openssl-provider-legacy libssl3t64 zlib1g libzstd1 libsystemd0 libasound2t64 libasound2-data libstdc++6 libattr1"

FROM ${KEYCLOAK_IMAGE} AS runtime

# The -dev image has no javac (jdk.compiler) - the JDK the application is built with (app/Dockerfile).
FROM ${JDK_IMAGE} AS healthcheck
COPY --chown=185:0 HealthCheck.java /tmp/health/
RUN javac --release 21 -d /tmp/health /tmp/health/HealthCheck.java

FROM ${KEYCLOAK_DEV_IMAGE} AS build
ARG REMOVE_PACKAGES
ENV KC_DB=postgres \
    KC_CACHE=local \
    KC_HEALTH_ENABLED=true \
    KC_METRICS_ENABLED=false \
    KC_HTTP_RELATIVE_PATH=/auth
RUN /opt/keycloak/bin/kc.sh build
COPY --from=runtime / /rootfs/
# Docker HEALTHCHECK without a shell: a compiled Java class (the runtime has only the JRE), see HealthCheck.java.
COPY --from=healthcheck /tmp/health/HealthCheck.class /rootfs/usr/share/keycloak/health/HealthCheck.class
SHELL ["/bin/bash", "-c"]
# Optimized Keycloak (build options persisted) into the runtime rootfs. /opt/keycloak is an absolute symlink -
# inside /rootfs always use the real path /usr/share/keycloak.
RUN set -euo pipefail; \
    for d in bin lib sbin; do [ "$(readlink /rootfs/$d)" = "usr/$d" ] || { echo "unexpected /$d in rootfs" >&2; exit 1; }; done; \
    rm -rf /rootfs/usr/share/keycloak/lib/quarkus; \
    cp -a "$(readlink -f /opt/keycloak)/lib/quarkus" /rootfs/usr/share/keycloak/lib/quarkus; \
    chown -R 65532:65532 /rootfs/usr/share/keycloak/lib/quarkus
# Slimming: files of the packages (dpkg of this -dev image, same packages), then the three dpkg registries
# of the rootfs (status.d/, status, info/) - scanners read all of them.
RUN set -euo pipefail; \
    R=/rootfs; removed=(); \
    for p in ${REMOVE_PACKAGES}; do \
      if ! dpkg -s "$p" >/dev/null 2>&1; then echo "slim: $p not in the base image - skipped" >&2; continue; fi; \
      removed+=("$p"); \
      while read -r f; do if [ -f "$R$f" ] || [ -L "$R$f" ]; then rm -f "$R$f"; fi; done < <(dpkg -L "$p"); \
      rm -f "$R/var/lib/dpkg/status.d/$p" "$R/var/lib/dpkg/status.d/$p".* "$R/var/lib/dpkg/info/$p".* "$R/var/lib/dpkg/info/$p":*; \
    done; \
    find "$R" -xdev -name 'libjsound.so' -delete; \
    rm -f "$R/bin/sh" "$R/usr/bin/sh"; \
    keep=$(printf '%s\n' "${removed[@]}"); \
    awk -v rm="$keep" 'BEGIN { n = split(rm, a, "\n"); for (i = 1; i <= n; i++) skip[a[i]] = 1; RS = ""; ORS = "\n\n" } \
         { if (match($0, /(^|\n)Package: [^\n]+/)) { p = substr($0, RSTART, RLENGTH); sub(/^\n?Package: /, "", p); if (p in skip) next } print }' \
         "$R/var/lib/dpkg/status" > /tmp/status && cat /tmp/status > "$R/var/lib/dpkg/status"; \
    for p in "${removed[@]}"; do \
      if grep -qx "Package: $p" "$R/var/lib/dpkg/status" || [ -e "$R/var/lib/dpkg/status.d/$p" ] || [ -e "$R/var/lib/dpkg/info/$p.list" ]; then \
        echo "slim: $p is still registered" >&2; exit 1; fi; \
    done; \
    echo "slim: removed ${#removed[@]} packages: ${removed[*]}"; \
    echo "slim: remaining: $(ls "$R/var/lib/dpkg/status.d" | grep -v '\.' | tr '\n' ' ')"
# Smoke test in the slimmed rootfs: the JVM starts and the Keycloak launcher loads (no shell needed).
# LD_LIBRARY_PATH only here: there is no /proc in docker build, so the $ORIGIN rpath of java cannot resolve
# inside chroot (in a running container it does).
RUN export LD_LIBRARY_PATH=/usr/lib/jvm/temurin-21/lib; \
    chroot --userspec=65532:65532 /rootfs /usr/lib/jvm/temurin-21/bin/java -version \
    && { chroot --userspec=65532:65532 /rootfs /usr/lib/jvm/temurin-21/bin/java -cp /usr/share/keycloak/health HealthCheck \
           http://127.0.0.1:1/ ; [ $? -eq 1 ]; } \
    && chroot --userspec=65532:65532 /rootfs /usr/lib/jvm/temurin-21/bin/java \
         -Dkc.home.dir=/usr/share/keycloak -cp /usr/share/keycloak/lib/quarkus-run.jar \
         io.quarkus.bootstrap.runner.QuarkusEntryPoint --version

# One layer, without the removed files.
FROM scratch
COPY --from=build /rootfs/ /
ENV JAVA_HOME=/usr/lib/jvm/temurin-21 \
    KC_RUN_IN_CONTAINER=true \
    LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8 \
    PATH=/usr/lib/jvm/temurin-21/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
USER 65532
WORKDIR /usr/share/keycloak
EXPOSE 8080 9000
# Readiness on the management port; the compose files set interval/start_period.
HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
  CMD ["/usr/lib/jvm/temurin-21/bin/java", "-cp", "/usr/share/keycloak/health", "HealthCheck"]
# The java command of kc.sh 26.8.2 (kc.sh start --optimized), without the shell around it.
ENTRYPOINT ["/usr/lib/jvm/temurin-21/bin/java", \
  "-Djava.util.concurrent.ForkJoinPool.common.threadFactory=io.quarkus.bootstrap.forkjoin.QuarkusForkJoinWorkerThreadFactory", \
  "-XX:MetaspaceSize=96M", "-XX:MaxMetaspaceSize=256m", \
  "-Dfile.encoding=UTF-8", "-Dsun.stdout.encoding=UTF-8", "-Dsun.err.encoding=UTF-8", \
  "-Dstdout.encoding=UTF-8", "-Dstderr.encoding=UTF-8", \
  "-XX:+ExitOnOutOfMemoryError", "-Djava.security.egd=file:/dev/urandom", "-XX:+UseG1GC", \
  "-XX:FlightRecorderOptions=stackdepth=512", "-Djdk.tls.rejectClientInitiatedRenegotiation=true", \
  "-XX:MaxRAMPercentage=70", "-XX:MinRAMPercentage=70", "-XX:InitialRAMPercentage=50", \
  "--add-opens=java.base/java.util=ALL-UNNAMED", "--add-opens=java.base/java.util.concurrent=ALL-UNNAMED", \
  "--add-opens=java.base/java.security=ALL-UNNAMED", "--add-opens=java.base/java.lang=ALL-UNNAMED", \
  "--enable-native-access=ALL-UNNAMED", \
  "-Duser.language=en", "-Duser.country=US", \
  "-Dkc.home.dir=/usr/share/keycloak", "-Djboss.server.config.dir=/usr/share/keycloak/conf", \
  "-Djava.util.logging.manager=org.jboss.logmanager.LogManager", \
  "-Dpicocli.disable.closures=true", "-Dquarkus-log-max-startup-records=10000", \
  "-cp", "/usr/share/keycloak/lib/quarkus-run.jar", "io.quarkus.bootstrap.runner.QuarkusEntryPoint"]
CMD ["start", "--optimized"]
