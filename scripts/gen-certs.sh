#!/bin/sh
# Creates: a private CA, two TLS certificates and the SP's SAML key pair.
set -eu
mkdir -p certs
cd certs

# 1. Private certificate authority
openssl req -x509 -newkey rsa:3072 -nodes -sha256 -days 300 \
  -keyout ca.key -out ca.crt -subj "/CN=Crypto Project CA" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -addext "keyUsage=critical,keyCertSign,cRLSign"

# 2. One TLS certificate per host, signed by the CA
for host in idp sp; do
  openssl req -newkey rsa:2048 -nodes -keyout "$host-tls.key" -out "$host-tls.csr" \
    -subj "/CN=$host.example.com"
  printf '%s\n' \
    "subjectAltName=DNS:$host.example.com" \
    "basicConstraints=CA:FALSE" \
    "keyUsage=critical,digitalSignature,keyEncipherment" \
    "extendedKeyUsage=serverAuth" > "$host-tls.ext"
  openssl x509 -req -in "$host-tls.csr" -CA ca.crt -CAkey ca.key -CAcreateserial \
    -sha256 -days 398 -extfile "$host-tls.ext" -out "$host-tls.crt"
  rm "$host-tls.csr" "$host-tls.ext"
done

# 3. SP SAML key pair (signs AuthnRequests, decrypts assertions). Not for TLS.
openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 300 \
  -keyout sp-saml.key -out sp-saml.crt -subj "/CN=sp.example.com SAML"

chmod 644 ./*.key