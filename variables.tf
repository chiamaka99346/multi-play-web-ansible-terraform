variable "aws_region" {
  default = "eu-north-1"
}

variable "vm_roles" {
  default = ["web1", "web2", "app1", "db1"]
}

variable "key_name" {
  default = "ansible-lab-key"
}