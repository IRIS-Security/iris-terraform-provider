# Copyright 2024-2025 Gilbert Martin / IRIS Security, Inc.
# All Rights Reserved.

variable "organization_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "environment_id" {
  type = string
}

variable "tags" {
  type = map(string)
}
