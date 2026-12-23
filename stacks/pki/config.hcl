# OpenBao: internal CA for the stack (PKI secrets engine + UI)
ui = true
disable_mlock = true

# Change example.test to your domain: it is used in OIDC redirects.
api_addr     = "https://pki.example.test"
cluster_addr = "http://pki-openbao:8201"

listener "tcp" {
  address     = "0.0.0.0:8200"
  # loopback only (published as 127.0.0.1:8200); enable TLS if you expose it
  tls_disable = 1
}

storage "raft" {
  path    = "/openbao/data"
  node_id = "node-1"
}
