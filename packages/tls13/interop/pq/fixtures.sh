#!/bin/sh
# Generate ephemeral reference credentials for the local interop test.
set -eu
openssl=$1
out=$2
mkdir -p "$out"
cd "$out"
"$openssl" genpkey -algorithm ML-DSA-87 -out root.key
"$openssl" req -new -x509 -key root.key -out root.pem -subj /CN=TLS-Test-Root -days 7 \
  -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign
"$openssl" genpkey -algorithm ML-DSA-87 -out leaf.key -provparam ml-dsa.output_formats=seed-only
"$openssl" genpkey -algorithm ML-DSA-87 -out client-mldsa.key -provparam ml-dsa.output_formats=seed-only
"$openssl" genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out client-p256.key

issue() {
  name=$1
  serial=$2
  "$openssl" req -new -key "$name.key" -out "$name.csr" -subj "/CN=$name"
  "$openssl" x509 -req -in "$name.csr" -CA root.pem -CAkey root.key \
    -out "$name.pem" -days 7 -set_serial "$serial" -extfile "$name.ext"
  "$openssl" x509 -in "$name.pem" -outform DER -out "$name.der"
}

printf '%s\n' subjectAltName=DNS:localhost,DNS:example.com basicConstraints=critical,CA:FALSE \
  extendedKeyUsage=serverAuth keyUsage=critical,digitalSignature > leaf.ext
printf '%s\n' basicConstraints=critical,CA:FALSE extendedKeyUsage=clientAuth \
  keyUsage=critical,digitalSignature > client-mldsa.ext
cp client-mldsa.ext client-p256.ext
issue leaf 2
issue client-mldsa 3
issue client-p256 4
"$openssl" x509 -in root.pem -outform DER -out root.der
"$openssl" genpkey -algorithm ML-DSA-87 -out other-root.key
"$openssl" req -new -x509 -key other-root.key -out other-root.pem -subj /CN=Other-Test-Root \
  -days 7 -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign
"$openssl" x509 -in other-root.pem -outform DER -out other-root.der

for kind in rsae pss; do
  ca="client-ca-$kind"
  if [ "$kind" = rsae ]; then
    "$openssl" genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$ca.key"
  else
    "$openssl" genpkey -algorithm RSA-PSS -pkeyopt rsa_keygen_bits:2048 \
      -pkeyopt rsa_pss_keygen_md:sha256 -pkeyopt rsa_pss_keygen_mgf1_md:sha256 \
      -pkeyopt rsa_pss_keygen_saltlen:32 -out "$ca.key"
  fi
  set --
  if [ "$kind" = pss ]; then
    set -- -sigopt rsa_padding_mode:pss -sigopt rsa_mgf1_md:sha256 -sigopt rsa_pss_saltlen:32
  fi
  "$openssl" req -new -x509 -key "$ca.key" -out "$ca.pem" -subj "/CN=$ca" -days 7 -sha256 "$@" \
    -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign
  "$openssl" x509 -in "$ca.pem" -outform DER -out "$ca.der"
  leaf="client-p256-$kind"
  cp client-p256.key "$leaf.key"
  "$openssl" x509 -req -in client-p256.csr -CA "$ca.pem" -CAkey "$ca.key" \
    -out "$leaf.pem" -days 7 -set_serial 5 -extfile client-p256.ext -sha256 \
    -sigopt rsa_padding_mode:pss -sigopt rsa_mgf1_md:sha256 -sigopt rsa_pss_saltlen:32
  "$openssl" x509 -in "$leaf.pem" -outform DER -out "$leaf.der"
done
