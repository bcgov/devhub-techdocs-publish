# need -dev variant as we need a package manager at build time. this is a single stage build as we need a "mixed runtime" with both node and python environments.
FROM cgr.dev/chainguard/node:latest-dev@sha256:0bd913931dd2766fd3768a85fb8dfb1d315fe660789c522a229e5415abaa6c36

# required at image build time to install packages using package manager
USER root

# update image and create a virtualenv after installing required, missing python dependencies
RUN  apk update && apk add python3 py3-pip py3-virtualenv jq && python -m venv /.virtualenvs/techdocs

COPY requirements.txt /requirements.txt
# install techdocs dependencies into the virtualenv created above then install node dependency
RUN \
/.virtualenvs/techdocs/bin/pip install -r /requirements.txt && \
npm install -g @techdocs/cli@1.15.1 && \
mkdir /mkpatcher_scripts

# install `htmltest` for testing links and other things within generated HTML
ENV HTMLTEST_VERSION=0.17.0
ENV HTMLTEST_SHA256=00fa138c94a8821e6fc62ba0089ab3d7be5e0eee5ffbba9c3c33daa3d37ad1fd
RUN apk add curl && \
    curl -L -o /tmp/htmltest.tar.gz \
    "https://github.com/wjdp/htmltest/releases/download/v${HTMLTEST_VERSION}/htmltest_${HTMLTEST_VERSION}_linux_arm64.tar.gz" && \
    echo "${HTMLTEST_SHA256}  /tmp/htmltest.tar.gz" | sha256sum -c - && \
    tar xzf /tmp/htmltest.tar.gz -C / && \
    rm /tmp/htmltest.tar.gz

COPY .htmltest.yml /.htmltest.yml
COPY entrypoint.sh /entrypoint.sh
COPY mkpatcher_scripts /mkpatcher_scripts

# arbitrary, non-root user for runtime
USER 1001:1001

ENTRYPOINT ["/entrypoint.sh"]
