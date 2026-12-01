# Docker Hub: conchoid/dependency-check:v13.0.0-2-trixie
# Multi-architecture image (linux/amd64, linux/arm64). Build with buildx.
ARG TARGETARCH

FROM conchoid/debian:trixie-2-slim AS git-lfs-amd64
FROM conchoid/debian:trixie-2-slim-arm64 AS git-lfs-arm64
FROM git-lfs-${TARGETARCH} AS git-lfs

FROM debian:trixie-slim
ARG TARGETARCH

# Preset locale to en_US.UTF-8 and install common tools
RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
       locales \
       git \
       ssh \
       connect-proxy \
       curl \
       ca-certificates \
    && localedef -i en_US -c -f UTF-8 -A /usr/share/locale/locale.alias en_US.UTF-8 \
    && rm -rf /etc/ssh/ssh_host_*_key \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY --from=git-lfs /usr/local/bin/git-lfs /usr/local/bin/git-lfs
RUN git lfs install

ENV LANG=en_US.utf8

ENV SETUP_HOME=/opt/dependencycheck

ENV CURL_RETRY_OPT='--retry 3 --max-time 180 --retry-max-time 300'
ENV JVM_PATH=/opt/java/openjdk
RUN mkdir -p ${JVM_PATH}

# Install openjdk11 (Eclipse Temurin)
RUN cd ${JVM_PATH} \
    && case "${TARGETARCH}" in \
         amd64) jdk_arch=x64; jdk_sha=5c3f68887c325d36d852ba534303e1f5f1f5cae7d6cc1e951d73e0d8e98a058d ;; \
         arm64) jdk_arch=aarch64; jdk_sha=f27033e6f7523c1b0b2565a78e9c0e0abe5596a854ce00ca04ec1b06ece7a935 ;; \
         *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
       esac \
    && jdk_file="OpenJDK11U-jdk_${jdk_arch}_linux_hotspot_11.0.32.1_1.tar.gz" \
    && curl $CURL_RETRY_OPT -fSLO "https://github.com/adoptium/temurin11-binaries/releases/download/jdk-11.0.32.1%2B1/${jdk_file}" \
    && echo "${jdk_sha} ${jdk_file}" | sha256sum -c - \
    && tar zxf "${jdk_file}" -C ${JVM_PATH} \
    && rm "${jdk_file}"

ENV JAVA_HOME=${JVM_PATH}/jdk-11.0.32.1+1
ENV JENV_ROOT=/opt/jenv
ENV PATH="${JENV_ROOT}/shims:${JENV_ROOT}/bin:$JAVA_HOME/bin:$PATH"

COPY ./setup.sh $SETUP_HOME/
RUN $SETUP_HOME/setup.sh $SETUP_HOME && rm -f $SETUP_HOME/setup.sh

# NVD database (odc.mv.db) built locally; see UPDATE_DB.md. No API key is baked in.
COPY --chmod=777 data/ /opt/dependency-check/data/
