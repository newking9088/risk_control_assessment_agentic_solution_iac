# Described and checked in ../modules/platform/variables.tf.
variable "name" {
  type = string
}

variable "environment" {
  type = string
}

variable "location" {
  type = string
}

variable "address_space" {
  type = string
}

variable "allowed_ip_ranges" {
  type = list(string)
}

variable "admin_object_ids" {
  type = map(string)
}

variable "workload_object_id" {
  type = string
}

variable "features" {
  type = map(bool)
}
