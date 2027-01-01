# The only file that differs between environments. Every value is an example.
name          = "rca"
environment   = "stage"
location      = "eastus2"
address_space = "10.20.32.0/20"

# 203.0.113.0/24 is reserved for documentation (RFC 5737). Use your own range.
allowed_ip_ranges = ["203.0.113.0/24"]

# Placeholders. Use object IDs from your own Entra ID tenant.
admin_object_ids   = { example_admin = "00000000-0000-0000-0000-000000000001" }
workload_object_id = "00000000-0000-0000-0000-000000000002"

# Everything is off by default. Turn on what the product needs.
features = {
  customer_managed_keys = false
  diagnostic_logging    = false
  storage               = false
  redis                 = false
  postgres              = false
  document_intelligence = false
  service_bus           = false
  search                = false
  databricks            = false
  data_factory          = false
  synapse               = false
}
