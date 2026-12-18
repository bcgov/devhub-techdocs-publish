# need -dev variant as we need a package manager at build time. this is a single stage build as we need a "mixed runtime" with both node and python environments.
FROM cgr.dev/chainguard/node:latest-dev@sha256:0bd913931dd2766fd3768a85fb8dfb1d315fe660789c522a229e5415abaa6c36

ARG TARGETARCH

# required at image build time to install packages using package manager
USER root

# update image and create a virtualenv after installing required, missing python dependencies
RUN  apk update && apk add python3 py3-pip py3-virtualenv jq ca-certificates curl openssl && python -m venv /.virtualenvs/techdocs

# Use SwissSign's certificate-distribution endpoints
# https://www.swisssign.com/en/support/ca-prod
RUN mkdir -p /usr/local/share/ca-certificates && \
    curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --retry 3 --connect-timeout 15 --max-time 60 \
        'https://swisssign.net/cgi-bin/authority/download/5B257B96A465517EB839F3C078665EE83AE7F0EE.pem' \
        -o /tmp/swisssign-gold.pem && \
    openssl x509 -in /tmp/swisssign-gold.pem -outform DER -out /tmp/swisssign-gold.der && \
    curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --retry 3 --connect-timeout 15 --max-time 60 \
        'https://aia.swisssign.ch/air-aeff374d-0f7a-4c55-a034-1440290cfa32' \
        -o /tmp/swisssign-rsa-tls-root.der && \
    echo '62dd0be9b9f50a163ea0f8e75c053b1eca57ea55c8688f647c6881f2c8357b95  /tmp/swisssign-gold.der' | sha256sum -c - && \
    echo '288b4a9f605b09b999b215850825c81f9b537dbaf23664aca98bf6ba98edc379  /tmp/swisssign-rsa-tls-root.der' | sha256sum -c - && \
    openssl x509 -inform DER -in /tmp/swisssign-gold.der \
        -out /usr/local/share/ca-certificates/swisssign-gold.crt && \
    openssl x509 -inform DER -in /tmp/swisssign-rsa-tls-root.der \
        -out /usr/local/share/ca-certificates/swisssign-rsa-tls-root.crt && \
    openssl verify -check_ss_sig -CAfile /usr/local/share/ca-certificates/swisssign-gold.crt \
        /usr/local/share/ca-certificates/swisssign-gold.crt \
        /usr/local/share/ca-certificates/swisssign-rsa-tls-root.crt && \
    update-ca-certificates && \
    cat /usr/local/share/ca-certificates/swisssign-gold.crt \
        /usr/local/share/ca-certificates/swisssign-rsa-tls-root.crt \
        > /usr/local/share/ca-certificates/swisssign-tls-chain.pem && \
    rm /tmp/swisssign-gold.pem /tmp/swisssign-gold.der /tmp/swisssign-rsa-tls-root.der
ENV NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/swisssign-tls-chain.pem

COPY requirements.txt /requirements.txt
# install techdocs dependencies into the virtualenv created above then install node dependency
RUN \
/.virtualenvs/techdocs/bin/pip install -r /requirements.txt && \
npm install -g @techdocs/cli@1.15.1 && \
mkdir /mkpatcher_scripts

# install `htmltest` for testing links and other things within generated HTML
ENV HTMLTEST_VERSION=0.17.0
RUN case "${TARGETARCH}" in \
        amd64) HTMLTEST_ARCH=amd64; HTMLTEST_SHA256=775c597ee74899d6002cd2d93076f897f4ba68686bceabe2e5d72e84c57bc0fb ;; \
        arm64) HTMLTEST_ARCH=arm64; HTMLTEST_SHA256=00fa138c94a8821e6fc62ba0089ab3d7be5e0eee5ffbba9c3c33daa3d37ad1fd ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -L -o /tmp/htmltest.tar.gz \
    "https://github.com/wjdp/htmltest/releases/download/v${HTMLTEST_VERSION}/htmltest_${HTMLTEST_VERSION}_linux_${HTMLTEST_ARCH}.tar.gz" && \
    echo "${HTMLTEST_SHA256}  /tmp/htmltest.tar.gz" | sha256sum -c - && \
    tar xzf /tmp/htmltest.tar.gz -C / && \
    rm /tmp/htmltest.tar.gz

COPY .htmltest.yml /.htmltest.yml
COPY entrypoint.sh /entrypoint.sh
COPY get_supported_mkdocs_plugins.py /get_supported_mkdocs_plugins.py
COPY mkpatcher_scripts /mkpatcher_scripts

# arbitrary, non-root user for runtime
USER 1001:1001

ENTRYPOINT ["/entrypoint.sh"]
