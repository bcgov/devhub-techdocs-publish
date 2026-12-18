# need -dev variant as we need a package manager at build time. this is a single stage build as we need a "mixed runtime" with both node and python environments.
FROM cgr.dev/chainguard/node:latest-dev@sha256:0bd913931dd2766fd3768a85fb8dfb1d315fe660789c522a229e5415abaa6c36

# required at image build time to install packages using package manager
USER root

# update image and create a virtualenv after installing required, missing python dependencies
RUN  apk update && apk add python3 py3-pip py3-virtualenv jq ca-certificates curl openssl && python -m venv /.virtualenvs/techdocs

# Install the SwissSign CA bundle into the system trust store
COPY certs/SwissSignRootCert-Dec-2026.crt /usr/local/share/ca-certificates/SwissSignRootCert-Dec-2026.crt
RUN openssl crl2pkcs7 -nocrl -certfile /usr/local/share/ca-certificates/SwissSignRootCert-Dec-2026.crt >/dev/null && \
    update-ca-certificates
ENV NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/SwissSignRootCert-Dec-2026.crt

COPY requirements.txt /requirements.txt
# install techdocs dependencies into the virtualenv created above then install node dependency
RUN \
/.virtualenvs/techdocs/bin/pip install -r /requirements.txt && \
npm install -g @techdocs/cli@1.9.0 @backstage/plugin-techdocs-node@1.14.6 && \
mkdir /mkpatcher_scripts

# install `htmltest` for testing links and other things within generated HTML
RUN \
curl https://htmltest.wjdp.uk | bash && \
mv ./bin/htmltest /htmltest

COPY .htmltest.yml /.htmltest.yml
COPY entrypoint.sh /entrypoint.sh
COPY mkpatcher_scripts /mkpatcher_scripts

# arbitrary, non-root user for runtime
USER 1001:1001

ENTRYPOINT ["/entrypoint.sh"]
