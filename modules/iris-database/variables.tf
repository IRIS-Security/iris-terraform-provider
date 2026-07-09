# Copyright 2024-2025 Gilbert Martin / IRIS Security, Inc.
# All Rights Reserved.

variable "size" {
  type = string
}

variable "organization_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "tags" {
  type = map(string)
}

variable "vpc_id" {
  type    = string
  default = ""
}

variable "subnet_ids" {
  type    = list(string)
  default = []
}

variable "db_password" {
  type      = string
  sensitive = true
  default   = ""
}
