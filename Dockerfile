############# builder
FROM --platform=$BUILDPLATFORM golang:1.27.4@sha256:6c84d962396dfb090cedb41e7ec9e9f979888641bb159a317a2bcb11c4f99bd5 AS builder
ARG TARGETARCH

WORKDIR /go/src/github.com/gardener/gardener-extension-networking-cilium

# cache deps before building and copying source so that we don't need to re-download as much
# and so that source changes don't invalidate our downloaded layer
COPY go.mod go.sum ./
RUN go mod download

COPY . .

ARG EFFECTIVE_VERSION

# Cross-compile natively on the build platform instead of running the toolchain under emulation.
# 'go install' places cross-compiled binaries in /go/bin/<goos>_<goarch>/ (and directly in /go/bin/ when
# target == host), so collect them in /out to get a stable path for the COPY steps below.
RUN GOOS=linux GOARCH=$TARGETARCH make install EFFECTIVE_VERSION=$EFFECTIVE_VERSION \
 && mkdir /out \
 && find /go/bin -type f -exec cp {} /out/ \;

############# gardener-extension-networking-cilium
FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS gardener-extension-networking-cilium
WORKDIR /

COPY --from=builder /out/gardener-extension-networking-cilium /gardener-extension-networking-cilium
ENTRYPOINT ["/gardener-extension-networking-cilium"]

############# gardener-extension-admission-cilium
FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS gardener-extension-admission-cilium
WORKDIR /

COPY --from=builder /out/gardener-extension-admission-cilium /gardener-extension-admission-cilium
ENTRYPOINT ["/gardener-extension-admission-cilium"]
